#if os(iOS)
  import AVFAudio
  import Synchronization
  import Testing

  @testable import EchoViewer

  /// What an iPhone or iPad tells of its sound output: here, as EchoViewer's own tests run on a Mac, which has none of
  /// it.
  struct OutputLossTests {
    // A notice's name, the number it carries under a key, and whether the output went away by it.
    private static let notices: [(name: Notification.Name, key: String, value: UInt, lost: Bool)] = [
      (
        AVAudioSession.routeChangeNotification, AVAudioSessionRouteChangeReasonKey,
        AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue, true
      ),
      (
        AVAudioSession.routeChangeNotification, AVAudioSessionRouteChangeReasonKey,
        AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue, false
      ),
      (
        AVAudioSession.interruptionNotification, AVAudioSessionInterruptionTypeKey,
        AVAudioSession.InterruptionType.began.rawValue, true
      ),
      (
        AVAudioSession.interruptionNotification, AVAudioSessionInterruptionTypeKey,
        AVAudioSession.InterruptionType.ended.rawValue, false
      ),
      (AVAudioSession.mediaServicesWereResetNotification, "", 0, true),
    ]

    @Test("headphones out, another app interrupting and a media restart are the output going away, and nothing else is")
    func notices() {
      let center = NotificationCenter()
      let losses = Mutex(0)
      let watches = OutputLoss.watch(on: center) { losses.withLock { $0 += 1 } }
      for notice in Self.notices {
        let before = losses.withLock { $0 }
        center.post(name: notice.name, object: nil, userInfo: [notice.key: notice.value])
        #expect(losses.withLock { $0 } - before == (notice.lost ? 1 : 0))
      }
      watches.forEach(center.removeObserver)
    }
  }
#endif
