import AVFAudio
import EchoWire
import Synchronization

/// This device's speaker through AVAudioEngine, for one setup: samples play one after another as they come, and while
/// more than ``mostWaiting`` waits to play, what comes is dropped, so sound never falls further behind than that. On
/// iOS it plays as media does, alongside other apps' sound and through the Silent switch, and stopping lets other apps
/// have the speaker back. It ends itself when the output changes under it, as when headphones are taken out.
actor SoundSpeaker {
  /// The most sound that waits to play. Not measured yet: the most a 20 ms profile's queue holds, twice over.
  static let mostWaiting = Duration.milliseconds(80)

  private let engine = AVAudioEngine()
  private let player = AVAudioPlayerNode()
  private let format: AVAudioFormat
  private let ended: @Sendable () -> Void
  // Frames scheduled and not yet played, counted down as the player is done with each buffer.
  private let waiting = Mutex(0)
  private let mostFrames = Int(SoundSpeaker.mostWaiting / .seconds(1) * Double(SoundProfile.sampleRate))
  private var watches: [any NSObjectProtocol] = []

  /// A speaker for sound of this many channels, not yet started; nil when there is no such format.
  ///
  /// - Parameters:
  ///   - channels: The channels.
  ///   - ended: Called once the output changed under it and it stopped, on no particular thread.
  init?(channels: Int, ended: @escaping @Sendable () -> Void) {
    guard
      let format = AVAudioFormat(
        standardFormatWithSampleRate: Double(SoundProfile.sampleRate),
        channels: AVAudioChannelCount(channels)
      )
    else {
      return nil
    }
    self.format = format
    self.ended = ended
  }

  /// Starts the speaker.
  ///
  /// - Returns: Whether it started.
  func start() -> Bool {
    do {
      #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try session.setActive(true)
      #endif
      engine.attach(player)
      engine.connect(player, to: engine.mainMixerNode, format: format)
      engine.prepare()
      try engine.start()
      player.play()
      watch()
      return true
    } catch {
      Log.sound.error("The speaker didn't start: \(error, privacy: .public)")
      stop()
      return false
    }
  }

  /// Plays samples after those before, unless too much waits.
  ///
  /// - Parameter samples: The samples, interleaved.
  func play(_ samples: [Float]) {
    let most = mostFrames
    guard let buffer = SoundDecoder.buffer(samples, in: format) else {
      return
    }
    let frames = Int(buffer.frameLength)
    let taken = waiting.withLock { waiting in
      guard waiting + frames <= most else {
        return false
      }
      waiting += frames
      return true
    }
    guard taken else {
      return
    }
    player.scheduleBuffer(buffer, completionCallbackType: .dataConsumed) { [weak self] _ in
      self?.waiting.withLock { $0 -= frames }
    }
  }

  /// Stops the speaker, dropping what waits.
  func stop() {
    for watch in watches {
      NotificationCenter.default.removeObserver(watch)
    }
    watches = []
    player.stop()
    engine.stop()
    #if os(iOS)
      do {
        try AVAudioSession.sharedInstance()
          .setActive(false, options: .notifyOthersOnDeactivation)
      } catch {
        Log.sound.error("The speaker didn't let go: \(error, privacy: .public)")
      }
    #endif
  }

  // The output changing under the engine stops it; so does, on iOS, the device it played on going away.
  private func watch() {
    let ended = ended
    let center = NotificationCenter.default
    watches.append(
      center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { _ in ended() }
    )
    #if os(iOS)
      watches.append(
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { note in
          let key = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
          if key == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            ended()
          }
        }
      )
    #endif
  }
}
