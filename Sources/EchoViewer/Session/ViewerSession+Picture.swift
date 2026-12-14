import EchoLink
import EchoWire
import Foundation

// The picture: each frame acknowledged as it arrives, decoded and drawn by the playback, and timed for the stats. A key
// frame that arrives while frames wait to be decoded takes their place, so a decoder that fell behind catches up at
// once.
extension ViewerSession {
  // Each frame is acknowledged the moment it arrives, so the shared Mac's window opens after a trip each way and not
  // after decoding and drawing; decoding runs in its own task, so arrival times are never held up by it. Once the
  // decoder has stopped and the frames waiting fill up, those that follow are left out until a key frame, which is
  // asked for once, takes their place.
  nonisolated func receive(
    _ link: Link,
    into decode: FrameQueue<(Frame, FrameRecord)>
  ) async throws(LinkError) {
    var skipping = false
    while true {
      let frame = try await link.video.receive()
      let received = HostTime.now()
      outbox.put(.frameAck(FrameAck(id: frame.id, received: received)))
      framesArrived.add(1, ordering: .relaxed)
      let record = FrameRecord(frame, received: received)
      measure.arrived(frame, at: received, bytes: record.bytes)
      if frame.flags.contains(.keyFrame) {
        skipping = false
      } else if skipping || FrameBacklog.full(decode.count) {
        if !skipping, asks.withLock({ $0.decodes }) {
          Log.picture.error("The decoder stopped with \(decode.count) frames waiting: asked for a key frame")
          try await link.control.send(.keyFrameRequest(KeyFrameRequest(generation: frame.generation)))
        }
        skipping = true
        continue
      }
      decode.put((frame, record))
    }
  }

  // Decodes the frames in the order they came; one with newer ones waiting is decoded, not drawn, unless the picture
  // went undrawn too long. A backlog that runs deep asks the Mac for a key frame, once until it drains or a key frame
  // comes.
  nonisolated func decode(
    _ frames: FrameQueue<(Frame, FrameRecord)>,
    on link: Link,
    shown: AsyncStream<(FrameRecord, UInt64, UInt64)>.Continuation
  ) async throws(LinkError) {
    var lastDrawn: Duration?
    var askedKey = false
    for await (frame, record) in frames {
      let waiting = frames.count
      let now = elapsed()
      let newest = FrameBacklog.draws(behind: waiting, undrawn: lastDrawn.map { now - $0 })
      if newest {
        lastDrawn = now
      }
      if FrameBacklog.overruns(waiting), !askedKey, asks.withLock({ $0.decodes }) {
        askedKey = true
        Log.picture.notice("Frames came faster than they decode, \(waiting) waiting: asked for a key frame")
        try await link.control.send(.keyFrameRequest(KeyFrameRequest(generation: frame.generation)))
      } else if waiting == 0 || frame.flags.contains(.keyFrame) {
        askedKey = false
      }
      measure.decoding(
        received: record.received,
        began: HostTime.now(),
        waiting: waiting,
        drawn: newest,
        dropped: frames.dropped
      )
      try await show(frame, record, newest: newest, on: link) { decoded, presented in
        shown.yield((record, decoded, presented))
      }
    }
  }

  nonisolated func record(_ shown: AsyncStream<(FrameRecord, UInt64, UInt64)>) async {
    for await (record, decoded, presented) in shown {
      await self.record(record, decoded: decoded, presented: presented)
    }
  }

  // A frame that doesn't decode asks for a key frame, and this Mac gives up on a stream whose key frames keep failing,
  // as `KeyFrameTries` decides. A frame with newer ones waiting is decoded, not drawn.
  private func show(
    _ frame: Frame,
    _ record: FrameRecord,
    newest: Bool,
    on link: Link,
    shown: @escaping @Sendable (UInt64, UInt64) -> Void
  ) async throws(LinkError) {
    guard asks.withLock({ $0.decodes }) else {
      return
    }
    let isKey = frame.flags.contains(.keyFrame)
    if awake.watchesFrames, SmallChange.keepsScreenLit(bytes: record.bytes) {
      lastFrame = elapsed()
    }
    tries.arrived(frame.generation)
    let draws = newest && asks.withLock { $0.pictureVisible } && tries.draws(isKey: isKey)
    let began = HostTime.now()
    let measure = measure
    // A frame drawn may be drawn within `present`, so its decode ends when the playback says, not when that returns.
    let decoded = await playback.present(frame, draws: draws, drawn: drawnHere) { decodedAt, presented in
      measure.decoded(began: began, ended: decodedAt)
      shown(decodedAt, presented)
    }
    if !draws {
      measure.decoded(began: began, ended: HostTime.now())
    }
    if decoded {
      tries.decoded(isKey: isKey)
      if isKey, watching?.cantDecode == true {
        watching?.pictureDecoded()
        publish()
      }
      return
    }
    switch tries.failed(isKey: isKey) {
    case .wait:
      break
    case .ask:
      try await link.control.send(.keyFrameRequest(KeyFrameRequest(generation: frame.generation)))
    case .giveUp:
      watching?.couldntDecode()
      publish()
    }
  }

  private func record(_ record: FrameRecord, decoded: UInt64, presented: UInt64) {
    if let offset = clocks.offset {
      let timing = FrameTiming(record, decoded: decoded, presented: presented, offset: offset)
      stats.add(timing)
      let lines = measure.presented(record, timing)
      #if DEBUG
        for line in lines {
          Log.picture.notice("Measured: \(line, privacy: .public)")
        }
      #endif
    }
  }

  // While the other Mac shows here, this device stays awake as `Wakefulness` says for whether the picture can be seen.
  // A change of sight that comes before the task that follows them waits in their stream, newest kept, and is applied
  // then; one applied twice changes nothing. A rule that holds no activity holds none.
  func stayAwake() {
    wakefulness = Wakefulness(pictureVisible: asks.withLock { $0.pictureVisible }, rule: awake)
    activity = wakefulness.options.isEmpty ? nil : Self.hold(wakefulness.options)
  }

  // The new activity begins before the old one ends, so this Mac is never let go between them.
  func pictureSeen(_ visible: Bool) {
    guard let held = activity, let options = wakefulness.picture(visible: visible) else {
      return
    }
    activity = Self.hold(options)
    ProcessInfo.processInfo.endActivity(held)
  }

  func letSleep() {
    if let activity {
      ProcessInfo.processInfo.endActivity(activity)
    }
    activity = nil
  }

  private static func hold(_ options: ProcessInfo.ActivityOptions) -> any NSObjectProtocol {
    ProcessInfo.processInfo.beginActivity(options: options, reason: "Showing another Mac")
  }

  // What a picture the sink took tells: the session's picture is drawn, on the session. Only a picture the window's
  // gate let through and the GPU drew counts, never one only meant to draw.
  nonisolated var drawnHere: @Sendable (PictureTag) -> Void {
    { [weak self] tag in
      // Unstructured: the render queue tells the session, never waits for it.
      Task { await self?.pictureDrawn(tag) }
    }
  }

  // A frame of this session reached the window: from now on it shows the picture rather than Connecting, nor says
  // none drew, and input that lands at a place goes to the display it is of, once the start of its generation says
  // which that is.
  func pictureDrawn(_ tag: PictureTag) {
    let stream = watching?.stream
    let display = stream?.generation == tag.generation ? stream?.display : nil
    let unseen = watching?.cantDecode == true
    watching?.pictureDrew()
    let seen = unseen && watching?.cantDecode == false
    guard
      seen || watching?.pictureShown == false || watching?.drawnGeneration != tag.generation
        || watching?.drawnDisplay != display
    else {
      return
    }
    watching?.pictureShown = true
    watching?.drawnGeneration = tag.generation
    watching?.drawnDisplay = display
    publish()
  }

  // How many ticks go between two log lines of the sound playing: one every 5 s.
  private static let ticksPerSoundLog = 5

  // Every second the picture's stats are worked out and logged, at notice so the log keeps them on disk, and how a
  // session went can be read from either Mac's log afterwards; they are shown, and so published, only while the
  // overlay is on. While sound plays its counts are logged every few ticks, so a run that never stops cleanly still
  // leaves them. Whether the screen should stay awake is judged on the same tick, and published when it flips.
  func publishStats() {
    let summary = stats.summary(at: HostTime.now())
    if let summary, summary.framesPerSecond > 0 {
      Log.picture.notice("Shown: \(summary.logLine, privacy: .public)")
    }
    if let line = measure.line(at: HostTime.now()) {
      Log.picture.notice("Measured: \(line, privacy: .public)")
    }
    let heard = soundCounts
    soundTicks = heard == nil ? 0 : soundTicks + 1
    if let heard, soundTicks.isMultiple(of: Self.ticksPerSoundLog) {
      Log.sound.notice("Hearing: \(heard.logLine, privacy: .public)")
    }
    let (showsStats, pictureVisible, quiet) = asks.withLock { ($0.showsStats, $0.pictureVisible, $0.screenQuiet) }
    let flipped = awake.watchesFrames && screenAwakeFlipped(pictureVisible: pictureVisible, quietAfter: quiet)
    // Counts kept while the stats are hidden would show a sound already stopped when they open again.
    if !showsStats, watching?.soundCounts != nil {
      watching?.soundCounts = nil
    }
    guard showsStats || flipped else {
      return
    }
    if showsStats {
      watching?.stats = summary
      watching?.soundCounts = heard
    }
    publish()
  }

  // Whether the screen should stay lit changed since the last tick, as the rule says from the last frame's time, with
  // the quiet time the app gave, if it gave one.
  private func screenAwakeFlipped(pictureVisible: Bool, quietAfter quiet: Duration?) -> Bool {
    let rule = awake.quiet(after: quiet)
    let now = rule.screenAwake(pictureVisible: pictureVisible, sinceFrame: lastFrame.map { elapsed() - $0 })
    guard let was = watching?.screenAwake, was != now else {
      return false
    }
    watching?.screenAwake = now
    return true
  }
}
