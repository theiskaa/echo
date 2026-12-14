import ScreenCaptureKit

/// The sound's ScreenCaptureKit stream, kept on an actor of its own, as nothing else may touch it. It is started once
/// and stopped once: a stop that comes while the start is under way is kept, and the stream is stopped as soon as it
/// started, so a start that answers late never leaves it running.
actor SoundStream {
  private var stream: SCStream?
  private var stopped = false

  /// Starts a stream made for the sound, unless it was stopped first.
  ///
  /// - Parameter made: The stream, its outputs added.
  /// - Returns: Whether it started and still runs; one that didn't is let go.
  func start(_ made: sending SCStream) async -> Bool {
    guard !stopped else {
      return false
    }
    stream = made
    let started = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
      made.startCapture { error in
        if let error {
          Log.sound.error("Sound didn't start: \(error, privacy: .public)")
        }
        done.resume(returning: error == nil)
      }
    }
    guard started, !stopped else {
      // Stopped while it started: the stream that started after all stops now.
      if started {
        await Self.stop(made)
      }
      stream = nil
      return false
    }
    return true
  }

  /// Stops the stream for good: the one running, or one whose start is under way once it starts.
  func stop() async {
    stopped = true
    guard let running = stream else {
      return
    }
    stream = nil
    await Self.stop(running)
  }

  private static func stop(_ running: SCStream) async {
    await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
      running.stopCapture { error in
        if let error {
          Log.sound.error("Sound didn't stop: \(error, privacy: .public)")
        }
        done.resume()
      }
    }
  }
}
