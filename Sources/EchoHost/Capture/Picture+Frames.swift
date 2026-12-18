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
      guard owner.life.halts == halts, owner.line.takes(width: width, height: height, shownAt: at) else {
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

  /// A new generation: nothing captured, waiting, due or being encoded for the old one goes out, and no picture is
  /// taken afresh for it.
  ///
  /// - Parameter keepingTools: Whether the stream changes part in place, so its converter and encoder may go on.
  func forgetFrames(keepingTools: Bool = false) {
    line.forget(keepingTools: keepingTools)
    wake?.task.cancel()
    wake = nil
    fresh?.cancel()
    fresh = nil
  }

  /// The stream changed part in place: should no picture of the new part come within ``freshWithin``, as a still
  /// screen may bring none, one is taken afresh, up to ``freshTries`` times while none comes.
  ///
  /// - Parameter id: The stream.
  func awaitPicture(of id: UInt64) {
    let generation = line.generation
    let pause = streaming.pause
    fresh?.cancel()
    // Unstructured: waits for the new part's first picture, and takes one when none came; the next generation or the
    // picture's end cancels it.
    fresh = Task {
      for _ in 0..<Self.freshTries {
        guard (try? await pause(Self.freshWithin)) != nil, !Task.isCancelled,
          await self.takePicture(of: id, for: generation)
        else {
          return
        }
      }
      Log.picture.error("No picture of the new part came, nor could one be taken; it waits for the screen to change")
    }
  }

  // Takes a picture of the stream afresh while its generation has none: whether to try again, as none could be taken.
  private func takePicture(of id: UInt64, for generation: UInt32) async -> Bool {
    // Only with the stream's filter up to date, leaving out every window that must reach no viewer: an update running
    // is waited for, and with one still owed it is tried again later.
    if let update = filterUpdate, update.stream == id {
      await update.done.wait()
    }
    guard line.generation == generation, !line.hasCapture, let (held, running) = life.held, held == id else {
      return false
    }
    guard !life.isChanging, filterUpdate?.stream != id, hidden.allows(life.leftOut) else {
      return true
    }
    let heard = life.changesHeard
    let now = streaming.now
    // The whole picture is new, as the first of a part is.
    let taken = await answered {
      await running.stream.snapshot()
        .map { picture in
          let whole = ChangedArea(nil, width: CVPixelBufferGetWidth(picture), height: CVPixelBufferGetHeight(picture))
          return Captured(picture: picture, at: now(), changed: whole)
        }
    }
    guard line.generation == generation, !line.hasCapture, life.holds(id) else {
      return false
    }
    // What it leaves out may have changed while it was taken: it goes only if nothing did.
    guard let taken = taken ?? nil, life.changesHeard == heard, hidden.allows(life.leftOut),
      line.takes(
        width: CVPixelBufferGetWidth(taken.picture),
        height: CVPixelBufferGetHeight(taken.picture),
        shownAt: taken.at
      )
    else {
      return true
    }
    line.shown(since: taken.at)
    if line.arrived(taken, at: streaming.now()) {
      proceed()
    }
    return false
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
      // One of a generation before back from the encoder this one shares: this one's encode may go now.
      break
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
      if let spacing = line.tallied(frame, as: request) {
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
    let stopped = change { $0.stop() }
    notify(.pictureFailed)
    // Unstructured: this runs inside an encode's callback, which can't wait; the stop follows on this actor.
    Task { await self.letGo(stopped) }
  }

  /// Stops a stream the picture let go.
  ///
  /// - Parameter running: The stream.
  func stop(_ running: Running?) async {
    await running?.stream.stop()
  }
}
