import CoreVideo
import EchoWire

extension Picture {
  /// The capture calls this on the capture queue, which is this actor's executor. A late picture of a stream since
  /// stopped or replaced, or of this one before a resize, is dropped, so it never goes out as the new display's first
  /// picture or at the wrong size.
  ///
  /// - Parameters:
  ///   - picture: The captured picture.
  ///   - at: When the screen showed it, in host time.
  ///   - changed: What changed in it.
  ///   - halts: How many times the picture had halted when the stream was made.
  nonisolated func deliver(_ picture: CVPixelBuffer, _ at: UInt64, _ changed: ChangedArea, under halts: UInt32) {
    let held = Captured(picture: picture, at: at, changed: changed)
    let width = CVPixelBufferGetWidth(picture)
    let height = CVPixelBufferGetHeight(picture)
    assumeIsolated { owner in
      guard owner.life.halts == halts, owner.line.size?.width == width, owner.line.size?.height == height else {
        return
      }
      // While a start is under way only the stream it starts gets here: its picture shows it runs.
      if let starting = owner.starting {
        owner.began(starting.id, .success(()))
      }
      if owner.line.arrived(held, at: owner.streaming.now()) {
        owner.proceed()
      }
    }
  }

  /// Does what the frame line says comes next: an encode, or a wait for its moment.
  func proceed() {
    switch line.next(at: streaming.now(), leaving: leaving) {
    case .encode(let held, let encoder, let request, let step):
      encode(held, with: encoder, as: request, for: step)
    case .wait(let until):
      arm(until)
    }
  }

  /// A new generation: nothing captured, waiting, due or being encoded for the old one goes out.
  func forgetFrames() {
    line.forget()
    wake?.task.cancel()
    wake = nil
  }

  private func encode(
    _ held: Captured,
    with encoder: Streaming.Encode,
    as request: EncodeRequest,
    for step: FrameSchedule.Step
  ) {
    let queue = queue
    let interval = Log.signposter.beginInterval("Encode", id: Log.signposter.makeSignpostID())
    let started = streaming.now()
    encoder(held.picture, request) { frame in
      Log.signposter.endInterval("Encode", interval)
      queue.async {
        self.assumeIsolated { $0.encoded(frame, as: request, of: held, for: step, started: started) }
      }
    }
  }

  private func encoded(
    _ frame: EncodedFrame?,
    as request: EncodeRequest,
    of held: Captured,
    for step: FrameSchedule.Step,
    started: UInt64
  ) {
    switch line.encoded(frame, as: request, of: held, for: step) {
    case .stale:
      return
    case .dropped(let remake):
      Log.picture.error("The encoder dropped a frame")
      if remake {
        remakeEncoder()
      }
    case .heldBack:
      break
    case .sent(var frame):
      frame.notes = line.notes(started: started, at: frame.encodedAt)
      emit(frame)
      let lines = line.tallied(frame, as: request, started: started)
      if let sent = lines.sent {
        Log.picture.notice("Sent: \(sent, privacy: .public)")
      }
      if let spacing = lines.spacing {
        Log.picture.notice("Spacing: \(spacing, privacy: .public)")
      }
    }
    proceed()
  }

  // One timer, set to the schedule's next moment; an earlier moment replaces it.
  private func arm(_ until: UInt64?) {
    guard let until, wake.map({ until < $0.at }) ?? true else {
      return
    }
    wake?.task.cancel()
    // One reading of the clock: two could straddle `until` and underflow.
    let now = streaming.now()
    let delay = until > now ? until - now : 0
    let pause = streaming.pause
    // Unstructured: wakes the schedule when nothing else will, such as when a still picture is due to be sharpened;
    // a sooner moment or a new stream cancels it.
    let task = Task {
      // Checked again on this actor: a timer replaced after its sleep ended must not clear its replacement.
      guard (try? await pause(.nanoseconds(Int64(clamping: delay)))) != nil, !Task.isCancelled else {
        return
      }
      self.woke()
    }
    wake = (until, task)
  }

  private func woke() {
    wake = nil
    proceed()
  }

  private func remakeEncoder() {
    let failures = FrameLine.failuresBeforeRemake
    Log.picture.error("The encoder failed \(failures) times in a row; making a new one")
    guard !line.remakeEncoder(streaming.encoder) else {
      return
    }
    // No picture without an encoder: halted at once, so samples still arriving go nowhere, and the stream stops,
    // as on every other way a picture fails. A new viewport from the viewer starts it again.
    Log.picture.error("A new encoder couldn't be made, or new ones encoded nothing; the picture stops")
    // The stream is taken now, so a start that is under way keeps the stream it is making.
    let running = change { $0.stop() }
    notify(.pictureFailed)
    // Unstructured: this runs inside an encode's callback, which can't wait; the stop follows on this actor.
    Task { await self.stop(running) }
  }

  /// Stops a stream the picture let go.
  ///
  /// - Parameter running: The stream.
  func stop(_ running: Running?) async {
    await running?.stream.stop()
  }
}
