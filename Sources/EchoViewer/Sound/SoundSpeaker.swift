import AVFAudio
import EchoWire

#if os(macOS)
  import CoreAudio
#endif

/// This device's speaker through AVAudioEngine, for one setup: a source the engine asks for each buffer it plays, on
/// its own thread, which the feed fills from the playout's chunks, so the sound waiting is timed by the speaker's own
/// clock and nothing scheduled ahead can run out between two wakes. On iOS it plays as media does, alongside other
/// apps' sound and through the Silent switch; one speaker at a time holds the audio session the app's speakers share
/// (``SpeakerSession``), and stopping lets other apps have it back, unless a newer speaker holds it by then. It ends
/// itself, once, when the output changes under it,
/// as when headphones are taken out, another app interrupts or the media services restart: it watches for that before
/// it starts. On a Mac the device it played on going away ends it, as does the output moving off headphones or AirPods
/// still there; a new output carries the sound on, as ``OutputChange`` says, and the press is told the output it plays
/// on from then.
actor SoundSpeaker {
  private let engine = AVAudioEngine()
  private let source: AVAudioSourceNode
  private let format: AVAudioFormat
  private let ended: @Sendable () -> Void
  private let moved: @Sendable (OutputMark) -> Void
  // The audio session it shares with the app's other speakers; none on a Mac, which has none.
  private let session: SpeakerSession?
  private var endedSaid = false
  private var stopped = false
  private var watches: [any NSObjectProtocol] = []
  #if os(macOS)
    // How long a change of output settles before what it did is looked at: a device leaving and the default output
    // moving to another may come as two changes, a moment apart. Not measured: a guess.
    private static let settle = Duration.milliseconds(250)
    // The output the engine plays on, as it last started.
    private var playsOn = OutputMark(output: .unknown)
    // When the engine last started again on a new output.
    private var restarted: Duration?
    // Whether a change of output is being looked at: changes meanwhile are part of it.
    private var settling = false
    // What the device it plays on plays from, watched where it has such a choice, as a built-in output's jack.
    private var sourceWatch: OutputSourceWatch?
  #endif

  /// A speaker for sound of this many channels, not yet started; nil when there is no such format.
  ///
  /// - Parameters:
  ///   - channels: The channels.
  ///   - pull: Fills each chunk it plays.
  ///   - session: The audio session it shares with the app's other speakers; none on a Mac.
  ///   - ended: Called once the output changed under it and it stopped, on no particular thread.
  ///   - moved: Called with the output it plays on each time it goes on to a new one, from then.
  init?(
    channels: Int,
    pull: @escaping SoundOutput.Pull,
    session: SpeakerSession?,
    ended: @escaping @Sendable () -> Void,
    moved: @escaping @Sendable (OutputMark) -> Void = { _ in }
  ) {
    guard
      let format = AVAudioFormat(
        standardFormatWithSampleRate: Double(SoundProfile.sampleRate),
        channels: AVAudioChannelCount(channels)
      )
    else {
      return nil
    }
    self.format = format
    self.session = session
    self.ended = ended
    self.moved = moved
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
      try session?.take(for: ObjectIdentifier(self))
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
        playsOn = MacOutputs.mark(of: engine.outputNode.auAudioUnit.deviceID)
        watchSource()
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
    #if os(macOS)
      sourceWatch?.stop()
      sourceWatch = nil
    #endif
    engine.stop()
    session?.letGo(for: ObjectIdentifier(self))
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
    // The output changed under the engine, which stopped: once it settles, the device it played on gone, or the
    // default output, which the engine follows, moved off the headphones or AirPods it played on, ends the speaker,
    // and otherwise it starts again on the output there is now, with what waits to play.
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
      let gone = playsOn.gone(losses: 0, isThere: MacOutputs.isThere)
      // AirPods taken out of the ears or put in their case stay there a while, the Mac already playing on its speakers.
      let left = playsOn.leftPersonal(for: MacOutputs.current())
      switch OutputChange.after(deviceGone: gone, leftPersonal: left, restarted: restarted, now: Hearing.uptime()) {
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
        playsOn = MacOutputs.mark(of: engine.outputNode.auAudioUnit.deviceID)
        watchSource()
        // Told as the engine follows it, so the press names the output that plays, not the one it began on.
        moved(playsOn)
        Log.sound.info("The speaker went on to a new output")
      } catch {
        Log.sound.error("The speaker didn't start again: \(error, privacy: .public)")
        end()
      }
    }

    // Watches what the device it plays on plays from, where it has such a choice, in place of any device before.
    private func watchSource() {
      sourceWatch?.stop()
      sourceWatch = nil
      guard case .device(let device) = playsOn.output else {
        return
      }
      sourceWatch = OutputSourceWatch(device: device.id) { [weak self] in
        // Unstructured: notices come on any thread; the speaker looks at what changed from its actor.
        Task { await self?.sourceChanged() }
      }
    }

    // What the device it plays on plays from changed while the device stayed, which the engine may never tell: off
    // the headphones in a built-in output's jack, its speakers playing in their place, ends the speaker; otherwise it
    // plays on, and the press is told what it plays on from then.
    private func sourceChanged() {
      guard !stopped, !endedSaid, case .device(let device) = playsOn.output else {
        return
      }
      let now = MacOutputs.mark(of: device.id)
      guard !playsOn.leftPersonal(for: now) else {
        end()
        return
      }
      guard now != playsOn else {
        return
      }
      playsOn = now
      moved(now)
    }
  #endif
}
