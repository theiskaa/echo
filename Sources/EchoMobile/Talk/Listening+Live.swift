import AVFAudio
import EchoViewer
import Speech

extension Listening {
  /// This device's microphone, heard by Apple's speech engine on the device alone.
  ///
  /// - Parameter session: The audio session the microphone shares with the app's speakers.
  /// - Returns: The seam.
  nonisolated static func live(sharing session: SpeakerSession) -> Listening {
    Listening(
      access: {
        switch AVAudioApplication.shared.recordPermission {
        case .undetermined: .notAsked
        case .granted: .allowed
        case .denied: .denied
        @unknown default: .denied
        }
      },
      ask: { await AVAudioApplication.requestRecordPermission() },
      language: { await SpeechLanguages.first(of: Locale.preferredLanguages, chosen: $0, in: .current) },
      languages: { await SpeechLanguages.all(of: Locale.preferredLanguages, in: .current) },
      isReady: { await SpeechLanguages.isReady($0) },
      prepare: { try await SpeechLanguages.prepare($0) },
      listen: { locale in
        let (heard, telling) = AsyncStream.makeStream(of: Heard.self)
        let listener = SpeechListener(
          microphone: Microphone(sharing: session, center: .default),
          telling: telling,
          clock: ContinuousClock()
        )
        // Unstructured: it runs until it has told how it ended; the reader of `heard` going cancels it.
        let running = Task { await listener.run(locale) }
        telling.onTermination = { _ in running.cancel() }
        return Listen(heard: heard) {
          // Unstructured: a hop to the listener, which ends by itself a moment later.
          Task { await listener.finish() }
        }
      },
      outputLosses: { session.losses },
      rest: { await SpeechModels.endRetention() }
    )
  }
}
