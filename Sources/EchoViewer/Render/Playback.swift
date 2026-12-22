import CoreVideo
import Dispatch
import EchoLink
import EchoWire

/// The viewer's picture: frames decoded and drawn on the render queue, which is this actor's executor. It keeps the
/// newest picture, so a still screen can be drawn again at a new window size.
actor Playback {
  // Unchecked: a decoded picture is never written after the decoder hands it over, and it stays on this actor.
  private struct Decoded: @unchecked Sendable {
    let picture: CVPixelBuffer
    let tag: PictureTag
  }

  // A picture to draw, of its frame, what to tell once the GPU drew it, and what once it reaches the screen, and
  // whether it is drawn again after the GPU failed it.
  private struct Drawing: Sendable {
    let decoded: Decoded
    let drawn: @Sendable (PictureTag) -> Void
    let shown: @Sendable (UInt64) -> Void
    var again = false
  }

  private let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.render", qos: .userInteractive)
  private var decoder = FrameDecoder()
  private var renderer: PictureSink?
  private var last: Decoded?
  private var pacing = PresentPacing<Drawing>()
  private let clock: any Clock<Duration>
  private let now: @Sendable () -> UInt64

  /// A picture not yet drawn anywhere.
  ///
  /// - Parameters:
  ///   - clock: What a picture that waits for its time sleeps on.
  ///   - now: Host time, which pictures are paced and stamped by.
  init(clock: any Clock<Duration>, now: @escaping @Sendable () -> UInt64) {
    self.clock = clock
    self.now = now
  }

  // Unsafe: the queue lives as long as this actor, which holds it.
  nonisolated var unownedExecutor: UnownedSerialExecutor {
    unsafe queue.asUnownedSerialExecutor()
  }

  /// The shortest of the last gaps between two landings, in nanoseconds, as the pacing believes it: one refresh of the
  /// display, or a multiple of it where the pictures came no oftener, as the shared Mac sends at most 60 a second. Nil
  /// until a gap was learned, for good on a display whose gaps are all outside the pacing's range, as at 30 Hz.
  var closest: UInt64? {
    pacing.learned
  }

  /// Draws into this sink from now on, such as a window's layer, and draws the newest picture into it.
  ///
  /// - Parameters:
  ///   - renderer: Where pictures are drawn.
  ///   - drawn: Told once the newest picture is drawn, as ``redraw(drawn:)`` tells.
  func use(_ renderer: PictureSink, drawn: @escaping @Sendable (PictureTag) -> Void = { _ in }) {
    self.renderer = renderer
    redraw(drawn: drawn)
  }

  /// Draws the newest picture again, as after the window changed size or came back into view.
  ///
  /// - Parameter drawn: Told once the GPU drew it, which one whose gate is shut, with no drawable, or failed by the
  ///   GPU, never is.
  /// - Returns: Whether there was a picture to draw.
  @discardableResult
  func redraw(drawn: @escaping @Sendable (PictureTag) -> Void = { _ in }) -> Bool {
    guard let last, renderer != nil else {
      return false
    }
    show(Drawing(decoded: last, drawn: drawn) { _ in })
    return true
  }

  /// Decodes a frame, and draws it when `draws`; `shown` gets when it was decoded and when it reached the screen, once
  /// it has. Every frame is decoded, as the next depends on it.
  ///
  /// - Parameters:
  ///   - frame: The frame.
  ///   - draws: Whether it is drawn: not while newer frames wait, or a key frame is awaited.
  ///   - drawn: Told once the GPU drew it, which one whose gate is shut, with no drawable, or failed by the GPU, never
  ///     is.
  ///   - shown: Receives the decode and presentation times, on no particular thread.
  /// - Returns: Whether it decoded; one that didn't needs a key frame.
  func present(
    _ frame: Frame,
    draws: Bool,
    drawn: @escaping @Sendable (PictureTag) -> Void = { _ in },
    shown: @escaping @Sendable (_ decoded: UInt64, _ presented: UInt64) -> Void
  ) -> Bool {
    let interval = Log.signposter.beginInterval("Decode", id: Log.signposter.makeSignpostID())
    let picture = decoder.decode(frame)
    Log.signposter.endInterval("Decode", interval)
    guard let picture else {
      return false
    }
    let decodedAt = now()
    let kept = Decoded(picture: picture, tag: PictureTag(frame))
    last = kept
    if draws {
      show(Drawing(decoded: kept, drawn: drawn) { presented in shown(decodedAt, presented) })
    }
    return true
  }

  // Draws now, or once the picture on its way has reached the screen or a refresh has passed, whichever `pacing` says.
  private func show(_ drawing: Drawing) {
    if let now = pacing.ready(drawing, at: now()) {
      draw(now)
    }
    setWake()
  }

  // A wake-up that comes before the waiting picture's time, as when a landing drew the one it was set for and a newer
  // one waits, is set again for it.
  private func wake() {
    if let next = pacing.due(at: now()) {
      draw(next)
    }
    setWake()
  }

  private func setWake() {
    guard let at = pacing.wakeToSet() else {
      return
    }
    let from = now()
    let wait = at > from ? at - from : 0
    // Unstructured: a picture that waits is drawn at its time even if no present lands and no newer frame comes.
    Task { [weak self, clock] in
      try? await clock.sleep(for: .nanoseconds(Int64(wait)))
      await self?.wake()
    }
  }

  private func draw(_ drawing: Drawing) {
    // Each picture's draw is marked for a trace, as each decode is, so a run on a device shows what drawing costs.
    let interval = Log.signposter.beginInterval("Draw", id: Log.signposter.makeSignpostID())
    defer {
      Log.signposter.endInterval("Draw", interval)
    }
    // Told drawn only once the GPU drew it: a picture it failed leaves the screen as it was.
    let drawn = renderer?.draw(drawing.decoded.picture, drawing.decoded.tag) { [weak self] presented, drew in
      drawing.shown(presented)
      if drew {
        drawing.drawn(drawing.decoded.tag)
      }
      // Unstructured: Metal says the picture reached the screen on its own thread; the newest that waited is drawn
      // on this actor.
      Task { await self?.reachedScreen(presented, drawing: drew ? nil : drawing) }
    }
    if drawn != true {
      pacing.notDrawn()
    }
  }

  // A picture the GPU failed is drawn once more while it is still the newest, as a still screen sends no other.
  private func reachedScreen(_ landed: UInt64, drawing failed: Drawing?) {
    if let next = pacing.presented(at: now(), landed: landed) {
      draw(next)
    } else if var failed, !failed.again, last?.tag == failed.decoded.tag {
      failed.again = true
      show(failed)
    }
  }
}
