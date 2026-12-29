import Foundation

#if os(iOS)
  import AVFAudio
  import EchoWire
#endif

extension SpeakerSession {
  /// The device's own audio session. On iOS its speakers play as media does, alongside other apps' sound and through
  /// the Silent switch, its microphone hears without quieting them, and stopping lets other apps have it back; every
  /// time the output goes away under the app it is counted, whether a speaker plays or not. A Mac has no audio session,
  /// so there it turns nothing on or off.
  ///
  /// - Returns: The session, for the app's life.
  public static func live() -> SpeakerSession {
    #if os(iOS)
      let session = SpeakerSession(
        switching: Switch(
          prepare: {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            // Asked for by the microphone alone: a speaker gives way to a ringing call as it always has.
            try? session.setPrefersNoInterruptionsFromSystemAlerts(false)
            // The sound comes at 48 kHz: played at that rate where the device can, so nothing is resampled.
            try? session.setPreferredSampleRate(Double(SoundProfile.sampleRate))
          },
          prepareToListen: {
            let session = AVAudioSession.sharedInstance()
            // Other apps' sound goes on where it plays. AirPods aren't taken for their microphone, which would make
            // that sound like a call's.
            try session.setCategory(
              .playAndRecord,
              mode: .default,
              options: [.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP, .allowAirPlay]
            )
            // Without these two it still hears: the haptics stay still, and a call that rings ends it.
            try? session.setAllowHapticsAndSystemSoundsDuringRecording(true)
            try? session.setPrefersNoInterruptionsFromSystemAlerts(true)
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
      session.countLosses(by: OutputLoss.watch)
      return session
    #else
      SpeakerSession(
        switching: Switch(prepare: {}, prepareToListen: {}, activate: {}, deactivate: {}),
        center: .default
      )
    #endif
  }
}
