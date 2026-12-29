import AVFAudio
import EchoViewer

/// This device's microphone, open once: made anew for each listening, so its mark in the status bar goes with it. It
/// holds the audio session the app's speakers share (``SpeakerSession``) from its opening to its closing.
actor Microphone {
  /// Why it didn't open: the device gives no sound to hear.
  struct NoInput: Error {}

  // The sound it asks for at a time, in seconds: the least the system gives, whatever is asked (measured on a Mac).
  private static let bufferLasts = 0.1

  private let engine = AVAudioEngine()
  private let session: SpeakerSession
  private let center: NotificationCenter
  // The format the microphone gives; nil unless it is open.
  private var format: AVAudioFormat?
  private var watches: [any NSObjectProtocol] = []

  /// A microphone, not yet open.
  ///
  /// - Parameters:
  ///   - session: The audio session it shares with the app's speakers.
  ///   - center: Where the system posts what takes it away.
  init(sharing session: SpeakerSession, center: NotificationCenter) {
    self.session = session
    self.center = center
  }

  /// Opens it, watching first for what takes it away.
  ///
  /// - Parameters:
  ///   - ear: Takes its sound, on a queue of the engine's own.
  ///   - lost: Told why it hears no more, on no particular thread: a call or another app took it, or it changed.
  /// - Throws: What kept it from opening; it is closed again by then.
  func open(into ear: Ear, lost: @escaping @Sendable (ListenEnd) -> Void) throws {
    watch(lost)
    do {
      try session.listen(for: ObjectIdentifier(self))
      // Read only now: until the session hears there is no input, and a tap on none stops the app.
      let input = engine.inputNode
      let format = input.inputFormat(forBus: 0)
      guard format.sampleRate > 0, format.channelCount > 0 else {
        throw NoInput()
      }
      self.format = format
      let frames = AVAudioFrameCount(format.sampleRate * Self.bufferLasts)
      // Sendable, as the engine calls it on a queue of its own.
      input.installTap(onBus: 0, bufferSize: frames, format: format) { @Sendable buffer, time in
        ear.take(buffer, at: time)
      }
      engine.prepare()
      try engine.start()
    } catch {
      close()
      throw error
    }
  }

  /// Closes it and lets the audio session go; nothing when it is closed.
  func close() {
    for watch in watches {
      center.removeObserver(watch)
    }
    watches = []
    if format != nil {
      engine.inputNode.removeTap(onBus: 0)
      engine.stop()
      format = nil
    }
    session.letGo(for: ObjectIdentifier(self))
  }

  private func watch(_ lost: @escaping @Sendable (ListenEnd) -> Void) {
    #if os(iOS)
      watches = SoundInterruption.watch(on: center) { lost(.taken) }
    #endif
    watches.append(
      center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
        // Unstructured: notices come on any thread; the microphone looks at what changed from its actor.
        Task { await self?.engineChanged(lost) }
      }
    )
  }

  // The engine stopped for a change of the device's sound. The same microphone, as when AirPods are put in to play,
  // goes on; another in its place ends it, as what was said meanwhile is lost.
  private func engineChanged(_ lost: @Sendable (ListenEnd) -> Void) {
    guard let format else {
      return
    }
    guard engine.inputNode.inputFormat(forBus: 0) == format, (try? engine.start()) != nil else {
      lost(.unavailable)
      return
    }
  }
}
