import ScreenCaptureKit

/// The sound's ScreenCaptureKit stream while it runs, kept on an actor of its own, as nothing else may touch it.
actor SoundStream {
  private var stream: SCStream?

  /// Starts a stream made for the sound, in place of none.
  ///
  /// - Parameter made: The stream, its outputs added.
  /// - Returns: Whether it started; one that didn't is let go.
  func start(_ made: sending SCStream) async -> Bool {
    stream = made
    let started = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
      made.startCapture { error in
        if let error {
          Log.sound.error("Sound didn't start: \(error, privacy: .public)")
        }
        done.resume(returning: error == nil)
      }
    }
    if !started {
      stream = nil
    }
    return started
  }

  /// Stops the stream, if one runs.
  func stop() async {
    guard let running = stream else {
      return
    }
    stream = nil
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
