#if os(iOS)
  import AVFAudio

  /// The device's output going away under the app: the device it played on gone, as headphones taken out, another app
  /// interrupting, or the media services restarting. A speaker ends for it and the session counts it, by the same rule.
  enum OutputLoss {
    /// Watches for it on `center`.
    ///
    /// - Parameters:
    ///   - center: Where the system posts it.
    ///   - lost: Told each time, on the thread that posted it.
    /// - Returns: The watches, which whoever asked removes.
    static func watch(on center: NotificationCenter, _ lost: @escaping @Sendable () -> Void) -> [any NSObjectProtocol] {
      [
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { note in
          let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
          if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            lost()
          }
        },
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { note in
          let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
          if kind == AVAudioSession.InterruptionType.began.rawValue {
            lost()
          }
        },
        center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { _ in
          lost()
        },
      ]
    }
  }
#endif
