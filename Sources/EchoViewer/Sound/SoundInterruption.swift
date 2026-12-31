#if os(iOS)
  import AVFAudio

  /// iOS taking this device's sound from the app, played or heard: a call or another app interrupting, or the media
  /// services restarting.
  public enum SoundInterruption {
    /// Watches for it on `center`.
    ///
    /// - Parameters:
    ///   - center: Where the system posts it.
    ///   - interrupted: Told each time, on the thread that posted it.
    /// - Returns: The watches, which whoever asked removes.
    public static func watch(
      on center: NotificationCenter,
      _ interrupted: @escaping @Sendable () -> Void
    ) -> [any NSObjectProtocol] {
      [
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { note in
          let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
          if kind == AVAudioSession.InterruptionType.began.rawValue {
            interrupted()
          }
        },
        center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { _ in
          interrupted()
        },
      ]
    }
  }
#endif
