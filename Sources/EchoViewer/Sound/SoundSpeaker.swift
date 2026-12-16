import AVFAudio
import EchoWire
import Synchronization

#if os(macOS)
  import CoreAudio
#endif

/// This device's speaker through AVAudioEngine, for one setup: a source the engine asks for each buffer it plays, on
/// its own thread, which the feed fills from the playout's chunks, so the sound waiting is timed by the speaker's own
/// clock and nothing scheduled ahead can run out between two wakes. On iOS it plays as media does, alongside other
/// apps' sound and through the Silent switch; one speaker at a time holds the audio session, and stopping lets other
/// apps have it back, unless a newer speaker holds it by then. It ends itself, once, when the output changes under it,
/// as when headphones are taken out, another app interrupts or the media services restart: it watches for that before
/// it starts. On a Mac only the device it played on going away ends it; a new output carries the sound on, as
/// ``OutputChange`` says.
actor SoundSpeaker {
  #if os(iOS)
    // The speaker holding the audio session, so a late stop of an earlier one leaves a newer one playing. Each speaker
    // takes it and turns the session on, or lets it go and turns it off, under this one lock, so no two of those
    // calls ever cross.
    private static let sessionHolder = Mutex<ObjectIdentifier?>(nil)
  #endif

  private let engine = AVAudioEngine()
  private let source: AVAudioSourceNode
  private let format: AVAudioFormat
  private let ended: @Sendable () -> Void
  private var endedSaid = false
  private var stopped = false
  private var watches: [any NSObjectProtocol] = []
  #if os(macOS)
    // How long a change of output settles before what it did is looked at: a device leaving and the default output
    // moving to another may come as two changes, a moment apart. Not measured: a guess.
    private static let settle = Duration.milliseconds(250)
    // The device the engine plays on, as it last started; nil when it couldn't be told.
    private var device: AudioObjectID?
    // When the engine last started again on a new output.
    private var restarted: Duration?
    // Whether a change of output is being looked at: changes meanwhile are part of it.
    private var settling = false
  #endif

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
    self.format = format
    self.ended = ended
    source = SoundSpeaker.speakerSource(format, playing: SoundFeed(channels: channels, pull: pull))
  }

  #if DEBUG
    // How much a debug build's check takes at a time: about 170 ms, within what a tap takes.
    private static let tapFrames: AVAudioFrameCount = 8_192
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
          // The sound comes at 48 kHz: played at that rate where the device can, so nothing is resampled.
          try? session.setPreferredSampleRate(Double(SoundProfile.sampleRate))
          holder = me
          try session.setActive(true)
        }
      #endif
      engine.attach(source)
      engine.connect(source, to: engine.mainMixerNode, format: format)
      #if DEBUG
        if let heard {
          engine.mainMixerNode.outputVolume = 0
          source.installTap(onBus: 0, bufferSize: Self.tapFrames, format: nil) {
            buffer,
            _ in
            heard(buffer)
          }
        }
      #endif
      engine.prepare()
      try engine.start()
      #if os(macOS)
        device = engine.outputNode.auAudioUnit.deviceID
      #endif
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

  private func end() {
    guard !endedSaid, !stopped else {
      return
    }
    endedSaid = true
    ended()
  }

  // On a Mac, the output changing under the engine is looked at once it settles. On iOS it ends the speaker, as do the
  // device it played on going away, an interruption and the media services restarting.
  private func watch() {
    let center = NotificationCenter.default
    #if os(macOS)
      let changed: @Sendable () -> Void = { [weak self] in
        // Unstructured: notices come on any thread; the speaker looks at what changed from its actor.
        Task { await self?.outputChanged() }
      }
      watches.append(
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { _ in changed() }
      )
    #else
      let end: @Sendable () -> Void = { [weak self] in
        // Unstructured: notices come on any thread; the speaker says it ended once, from its actor.
        Task { await self?.end() }
      }
      watches.append(
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { _ in end() }
      )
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

  #if os(macOS)
    // The output changed under the engine, which stopped: once it settles, the device it played on gone ends the
    // speaker, and otherwise it starts again on the output there is now, with what waits to play.
    private func outputChanged() async {
      guard !settling, !stopped, !endedSaid else {
        return
      }
      settling = true
      try? await Task.sleep(for: Self.settle)
      settling = false
      guard !stopped, !endedSaid else {
        return
      }
      // A device that can't be told counts as gone: muting is the safe way.
      let gone = device.map { !Self.isAlive($0) } ?? true
      switch OutputChange.after(deviceGone: gone, restarted: restarted, now: Hearing.uptime()) {
      case .end:
        end()
      case .restart:
        restart()
      }
    }

    // Starts the engine again on the output there is now, the mixer going to it in its format, as the engine first
    // connected them; with no output to go to, or a start that fails, the speaker ends.
    private func restart() {
      restarted = Hearing.uptime()
      let output = engine.outputNode.outputFormat(forBus: 0)
      guard output.channelCount > 0, output.sampleRate > 0 else {
        end()
        return
      }
      engine.connect(engine.mainMixerNode, to: engine.outputNode, format: output)
      engine.prepare()
      do {
        try engine.start()
        device = engine.outputNode.auAudioUnit.deviceID
        Log.sound.info("The speaker went on to a new output")
      } catch {
        Log.sound.error("The speaker didn't start again: \(error, privacy: .public)")
        end()
      }
    }

    // Whether a device is still on this Mac and alive.
    private static func isAlive(_ id: AudioObjectID) -> Bool {
      let devices = (try? AudioHardwareSystem.shared.devices) ?? []
      return devices.contains { $0.id == id } && (try? AudioHardwareDevice(id: id).isAlive) == true
    }
  #endif
}
