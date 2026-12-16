import Foundation

#if os(iOS)
  import AVFAudio
  import EchoWire
#endif

extension SpeakerSession {
  /// The device's own audio session. On iOS its speakers play as media does, alongside other apps' sound and through
  /// the Silent switch, and stopping lets other apps have it back; every time the output goes away under the app it
  /// is counted, whether a speaker plays or not. A Mac has no audio session, so there it turns nothing on or off.
  ///
  /// - Returns: The session, for the app's life.
  public static func live() -> SpeakerSession {
    #if os(iOS)
      let session = SpeakerSession(
        switching: Switch(
          prepare: {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            // The sound comes at 48 kHz: played at that rate where the device can, so nothing is resampled.
            try? session.setPreferredSampleRate(Double(SoundProfile.sampleRate))
          },
          activate: {
            try AVAudioSession.sharedInstance()
              .setActive(true)
          },
          deactivate: {
            try AVAudioSession.sharedInstance()
              .setActive(false, options: .notifyOthersOnDeactivation)
          }
        ),
        center: .default
      )
      session.countLosses()
      return session
    #else
      SpeakerSession(switching: Switch(prepare: {}, activate: {}, deactivate: {}), center: .default)
    #endif
  }

  #if os(iOS)
    // Counts, for the app's life, each time the output goes away as a speaker would end for it: the device it played
    // on gone, another app interrupting, or the media services restarting.
    private func countLosses() {
      let lost: @Sendable () -> Void = { [weak self] in self?.outputLost() }
      // Watched by the session, which removes them as it goes.
      watch(AVAudioSession.routeChangeNotification) { note in
        let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
          lost()
        }
      }
      watch(AVAudioSession.interruptionNotification) { note in
        let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        if kind == AVAudioSession.InterruptionType.began.rawValue {
          lost()
        }
      }
      watch(AVAudioSession.mediaServicesWereResetNotification) { _ in
        lost()
      }
    }
  #endif
}
