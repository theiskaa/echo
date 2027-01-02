import EchoLink
import EchoWire

extension HostSession {
  /// Reads the control lane for the session's life, never waiting on the screen. A kind a later viewer added is
  /// dropped.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError/garbled`` when the viewer sends what only this Mac may, or pairing, which has no place in a
  ///   session.
  func control(_ wires: Wires) async throws(LinkError) {
    var dropped = 0
    while true {
      let message = try await link.control.receiveKnown(dropped: &dropped)
      // The lane is in order: whatever the viewer said before this, a mute too, has arrived.
      wires.soundGuard.heard()
      wires.silence.withLock { $0.heard(at: waits.elapsed()) }
      switch message {
      case .viewport(let viewport):
        wires.show(viewport)
      case .keyFrameRequest(let request):
        capturing.keyFrame(request.generation)
      case .clockProbe(let probe):
        let received = HostTime.now()
        let reply = ClockReply(answering: probe, received: received, replied: HostTime.now())
        try await link.control.send(.clockReply(reply))
      case .clockReply(let reply):
        heard(reply, wires)
      case .frameCap(let cap):
        Log.picture.notice("The viewer asks for at most \(cap.rawValue, privacy: .public) new pictures a second")
        capturing.cap(cap)
      case .beat(let said):
        wires.beat.withLock { $0 = said }
      case .focusWanted(let said):
        wires.follow.yield(.wanted(said.wanted))
        if said.wanted {
          try await link.control.send(.typesLate(TypesLate()))
        }
      case .tailnetWanted:
        wires.wantTailnet.yield()
      case .keyRepeatWanted:
        wires.wantRepeat.yield()
      case .thingsWanted(let wanted):
        posting.here.hurry()
        wires.wantThings.yield(wanted)
      case .appIconWanted(let wanted):
        wires.wantIcon.yield(wanted)
      case .windowPictureWanted(let wanted):
        wires.wantPicture.yield(wanted)
      // Answered as it is read, so before the reply to any clock probe the viewer sent after it.
      case .keepsSentFilesWanted:
        try await link.control.send(.keepsSentFiles(KeepsSentFiles()))
      case .soundWanted(let wanted):
        wires.soundGuard.asked(wanted)
      case .soundReady(let ready):
        wires.soundGuard.readied(ready)
      // What only this Mac sends, and pairing, which a viewer may send but only before the session: neither has a
      // place here, which the sender alone can't say.
      case .hello, .pairCommit, .pairReveal, .pairInvite, .welcome, .pairValue, .pairResult, .inviteSpent, .displays,
        .streamStarted, .notice, .clipboard, .filesOffered, .dragOffered, .routes, .pointerShape, .focus, .actionOff,
        .tailnetMacs, .keyRepeatPace, .sound, .keepsSentFiles, .nothingCopied, .mayUnlock, .lid, .typesLate,
        .otherAccount, .things, .commands, .thingNotOpened, .appIcon, .windowPicture, .windowPlaced:
        throw .garbled
      }
    }
  }

  // The round trip on this Mac's clock alone, less the moment the viewer held the probe, for the side pace and, on the
  // picture's beat, the picture; and the way there, across the two clocks, which only differences make sense of.
  private func heard(_ reply: ClockReply, _ wires: Wires) {
    let now = HostTime.now()
    let held = reply.replied &- reply.received
    guard now >= reply.sent, now - reply.sent >= held else {
      return
    }
    let roundTrip = now - reply.sent - held
    wires.pacing.heard(.nanoseconds(Int64(clamping: roundTrip)), at: now)
    if ProbeBeat.timesPicture(reply.id) {
      capturing.probed(roundTrip, reply.received &- reply.sent, now)
    }
  }

  /// This Mac's clock probes, on the ticks ``ProbeBeat`` says, none while they rest: both are judged afresh each tick,
  /// so the first after a transfer's bytes start to go probes. Every tick but a resting one is numbered, whether or not
  /// it probes, so every fifth times the picture and every two hundredth logs the path however often probes go.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func probe(_ wires: Wires) async throws(LinkError) {
    var id: UInt32 = 0
    var resting = false
    while (try? await waits.pause(ProbeBeat.interval)) != nil {
      let said = wires.beat.withLock { $0 }
      let sendingSide = wires.pacing.isSending
      let rests = ProbeBeat.rests(
        beat: said,
        sendingSide: sendingSide,
        hearing: wires.soundGuard.isSending
      )
      if rests != resting {
        resting = rests
        Self.logRest(rests ? said : nil)
      }
      guard !rests else {
        continue
      }
      id &+= 1
      guard ProbeBeat.probes(id, sendingSide: sendingSide) else {
        continue
      }
      try await link.control.send(.clockProbe(ClockProbe(id: id, sent: HostTime.now())))
      if ProbeBeat.logsHealth(id) {
        wires.askHealth.yield()
      }
    }
  }

  // A rest's start, with the viewer's beat, or its end, for reading beside the viewer's log.
  private static func logRest(_ beat: Beat?) {
    if let beat {
      Log.sharing.notice("Resting while the viewer probes every \(beat.every, privacy: .public) ms")
    } else {
      Log.sharing.notice("Probing again")
    }
  }

  /// Logs what QUIC believes of the path.
  func logHealth() async {
    if let health = await link.health() {
      Log.sharing.notice("Link: \(health.logLine, privacy: .public); \(link.tally.logLine, privacy: .public)")
    }
  }
}
