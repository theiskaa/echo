import AVFAudio
import EchoWire
import Synchronization

/// This device's speaker through AVAudioEngine, for one setup: it keeps ``lead`` chunks scheduled, and as the player is
/// done with each it pulls the next, so the sound waiting is timed by the speaker's own clock. Its chunk buffers are
/// made once and used in turn. On iOS it plays as media does, alongside other apps' sound and through the Silent
/// switch; one speaker at a time holds the audio session, and stopping lets other apps have it back, unless a newer
/// speaker holds it by then. It ends itself, once, when the output changes under it, as when headphones are taken out,
/// another app interrupts or the media services restart: it watches for that before it starts.
actor SoundSpeaker {
  /// Frames in each chunk: 10 ms.
  static let chunkFrames = 480
  /// Chunks scheduled ahead of what plays: enough that a late wake on a busy device never starves the player.
  static let lead = 3

  #if os(iOS)
    // The speaker holding the audio session, so a late stop of an earlier one leaves a newer one playing. Each speaker
    // takes it and turns the session on, or lets it go and turns it off, under this one lock, so no two of those
    // calls ever cross.
    private static let sessionHolder = Mutex<ObjectIdentifier?>(nil)
  #endif

  private let engine = AVAudioEngine()
  private let player = AVAudioPlayerNode()
  private let format: AVAudioFormat
  private let pull: SoundOutput.Pull
  private let ended: @Sendable () -> Void
  private var endedSaid = false
  private var buffers: [AVAudioPCMBuffer] = []
  private var free: [Int] = []
  private var chunk: [Float]
  private var stopped = false
  private var watches: [any NSObjectProtocol] = []

  /// A speaker for sound of this many channels, not yet started; nil when there is no such format.
  ///
  /// - Parameters:
  ///   - channels: The channels.
  ///   - pull: Fills each chunk it plays.
  ///   - ended: Called once the output changed under it and it stopped, on no particular thread.
  init?(channels: Int, pull: @escaping SoundOutput.Pull, ended: @escaping @Sendable () -> Void) {
    guard
      let format = AVAudioFormat(
        standardFormatWithSampleRate: Double(SoundProfile.sampleRate),
        channels: AVAudioChannelCount(channels)
      )
    else {
      return nil
    }
    var buffers: [AVAudioPCMBuffer] = []
    for _ in 0...Self.lead {
      guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(Self.chunkFrames)) else {
        return nil
      }
      buffers.append(buffer)
    }
    self.format = format
    self.pull = pull
    self.ended = ended
    self.buffers = buffers
    free = Array(buffers.indices)
    chunk = [Float](repeating: 0, count: Self.chunkFrames * channels)
  }

  #if DEBUG
    // What a debug build's check of the device hears, which also makes the speaker silent.
    private var heard: (@Sendable (AVAudioPCMBuffer) -> Void)?

    /// Makes the speaker silent, for a debug build's check of the device alone, and hands what it plays to `heard`
    /// as it plays: called before it starts.
    ///
    /// - Parameter heard: Takes each buffer the speaker played, one plane a channel, on no particular thread.
    func probe(_ heard: @escaping @Sendable (AVAudioPCMBuffer) -> Void) {
      self.heard = heard
    }
  #endif

  /// Starts the speaker, watching for its output to change first.
  ///
  /// - Returns: Whether it started.
  func start() -> Bool {
    guard !stopped else {
      return false
    }
    watch()
    do {
      #if os(iOS)
        let me = ObjectIdentifier(self)
        try Self.sessionHolder.withLock { holder in
          let session = AVAudioSession.sharedInstance()
          try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
          holder = me
          try session.setActive(true)
        }
      #endif
      engine.attach(player)
      engine.connect(player, to: engine.mainMixerNode, format: format)
      #if DEBUG
        if let heard {
          engine.mainMixerNode.outputVolume = 0
          let frames = AVAudioFrameCount(Self.chunkFrames * 8)
          player.installTap(onBus: 0, bufferSize: frames, format: format) { buffer, _ in
            heard(buffer)
          }
        }
      #endif
      engine.prepare()
      try engine.start()
      for _ in 0..<Self.lead {
        schedule()
      }
      player.play()
      return true
    } catch {
      Log.sound.error("The speaker didn't start: \(error, privacy: .public)")
      stop()
      return false
    }
  }

  /// Stops the speaker for good, dropping what waits: nothing is scheduled after it.
  func stop() {
    guard !stopped else {
      return
    }
    stopped = true
    for watch in watches {
      NotificationCenter.default.removeObserver(watch)
    }
    watches = []
    player.stop()
    engine.stop()
    #if os(iOS)
      let me = ObjectIdentifier(self)
      Self.sessionHolder.withLock { holder in
        guard holder == me else {
          return
        }
        holder = nil
        do {
          try AVAudioSession.sharedInstance()
            .setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
          Log.sound.error("The speaker didn't let go: \(error, privacy: .public)")
        }
      }
    #endif
  }

  // Pulls the next chunk into a free buffer and schedules it, to be pulled again once the player is done with it.
  private func schedule() {
    guard !stopped, let index = free.popLast() else {
      return
    }
    let buffer = buffers[index]
    // Filled afresh each time, so a pull that fills nothing plays silence, never the chunk before.
    for sample in chunk.indices {
      chunk[sample] = 0
    }
    pull(&chunk)
    guard SoundDecoder.fill(buffer, with: chunk) else {
      free.append(index)
      return
    }
    player.scheduleBuffer(buffer, completionCallbackType: .dataConsumed) { [weak self] _ in
      // Unstructured: the player calls back on its own thread; the next chunk is pulled on this actor.
      Task { await self?.done(with: index) }
    }
  }

  private func end() {
    guard !endedSaid, !stopped else {
      return
    }
    endedSaid = true
    ended()
  }

  private func done(with index: Int) {
    free.append(index)
    schedule()
  }

  // The output changing under the engine ends it; so do, on iOS, the device it played on going away, an interruption
  // and the media services restarting.
  private func watch() {
    let end: @Sendable () -> Void = { [weak self] in
      // Unstructured: notices come on any thread; the speaker says it ended once, from its actor.
      Task { await self?.end() }
    }
    let center = NotificationCenter.default
    watches.append(
      center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { _ in end() }
    )
    #if os(iOS)
      watches.append(
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { note in
          let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
          if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            end()
          }
        }
      )
      watches.append(
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { note in
          let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
          if kind == AVAudioSession.InterruptionType.began.rawValue {
            end()
          }
        }
      )
      watches.append(
        center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { _ in
          end()
        }
      )
    #endif
  }
}
