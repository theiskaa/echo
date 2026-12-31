import EchoLink
import EchoWire

// What the shared Mac says on the control lane.
extension ViewerSession {
  func control(_ link: Link, spoken: Ending) async throws(LinkError) {
    var tailnet = TailnetAsk()
    var dropped = 0
    var repeatAsked = false
    var welcomed = false
    var keeping = KeepAsk()
    // Files asked to be kept wait until this session knows whether the Mac keeps them.
    transfers?.otherMacKeeps(nil)
    while true {
      // A kind a later shared Mac added is dropped.
      let message = try await link.control.receiveKnown(dropped: &dropped)
      guard message.sender != .viewer else {
        throw .garbled
      }
      if case .welcome = message {
        // Welcomed again once let in, as only a shared Mac that reads the ask is: one from before would end the session
        // on it. Asked once, from this reader, so only an answer read after the ask is taken: only a viewer that can't
        // read Tailscale itself asks.
        if calls.tailnetMacs != nil, tailnet.ask() {
          try await link.control.send(.tailnetWanted(TailnetWanted()))
        }
        // How a held key repeats there is asked for the same way, once, by a viewer that makes the repeats.
        if calls.keyRepeat != nil, !repeatAsked {
          repeatAsked = true
          try await link.control.send(.keyRepeatWanted(KeyRepeatWanted()))
        }
        // Whether sent files are kept there is asked the same way, once, by an iPad or iPhone, which sends them so.
        if keeping.asks(KeepAsk.isAsked(by: device) && transfers != nil) {
          try await link.control.send(.keepsSentFilesWanted(KeepsSentFilesWanted()))
          keeping.sent(at: now())
        }
        // Sound is asked only of a Mac that welcomed again, which drops an ask it doesn't read.
        if !welcomed {
          welcomed = true
          hearSound(.welcomed)
          asks.withLock { $0.welcomeAgain() }
          asked.say()
        }
        continue
      }
      // The second welcome comes as the viewer is let in, before the session takes its streams; all else comes from the
      // session, the first word of a Mac from before the second welcome too.
      if !spoken.hasEnded, !welcomed {
        hearSound(.spoke)
      }
      if !spoken.hasEnded, let keeps = keeping.spoke() {
        transfers?.otherMacKeeps(keeps)
      }
      spoken.finish()
      if case .keepsSentFiles = message {
        if let keeps = keeping.answered() {
          transfers?.otherMacKeeps(keeps)
        }
        continue
      }
      if case .clockReply(let reply) = message, let keeps = keeping.replied(reply) {
        transfers?.otherMacKeeps(keeps)
      }
      if case .clockProbe(let probe) = message {
        // The shared Mac times the path with these for its pacing: answered at once, from this reader.
        let received = now()
        let reply = ClockReply(answering: probe, received: received, replied: now())
        try await link.control.send(.clockReply(reply))
        continue
      }
      if case .tailnetMacs(let macs) = message {
        if let list = tailnet.answer(macs) {
          calls.tailnetMacs?(link.peer, list)
        }
        continue
      }
      if case .routes(let routes) = message {
        tailnet.heard(routes)
      }
      if case .sound(let state) = message {
        hearSound(.answered(state))
        continue
      }
      if try heard(message) {
        publish()
      }
    }
  }

  // Takes in one message, and says whether what the session shows may have changed with it: what is told on its own,
  // a shape changing or the like, never reports the session again.
  private func heard(_ message: ControlMessage) throws(LinkError) -> Bool {
    switch message {
    case .clockReply(let reply):
      replied(reply)
    case .displays(let displays):
      let failed = watching?.pictureProblem == .pictureFailed
      watching?.describe(displays)
      // Displays listed after the picture failed may say the Mac has recovered: the picture shown is asked for again,
      // which the Mac answers with its start, or with the failure again.
      if failed, !displays.list.isEmpty {
        asks.withLock { $0.askAgain() }
        asked.say()
      }
    case .notice(.ended):
      // Stopped there: shown at once, and the visit ends rather than connecting again.
      watching?.note(.ended)
      publish()
      throw .closed
    case .notice(let notice):
      watching?.note(notice)
    case .mayUnlock(let may):
      watching?.mayUnlock = may.allowed
    case .lid(let lid):
      watching?.lidClosed = lid.closed
    case .typesLate:
      watching?.typesLate = true
    case .otherAccount:
      // Told at once, as the link may end before the notice that follows, and the visit still ends for it.
      watching?.otherAccount = true
    case .streamStarted(let started):
      #if DEBUG
        measure.started(started, at: now())
      #endif
      watching?.pictureStarted(started)
    case .clipboard(let text):
      watching?.clipboardNotAllowed = false
      calls.copied(text)
    case .nothingCopied(let nothing):
      // Judged where it is acted on (``answersNewest(_:)``), as a newer let go may go before then.
      calls.nothingCopied(nothing)
      return false
    case .filesOffered(let files):
      watching?.clipboardNotAllowed = false
      if let fetching {
        calls.offered(files, fetching)
      }
    case .dragOffered(let drag):
      if let fetching {
        calls.dragged(drag, fetching)
      }
    case .routes(let routes):
      self.routes = routes.list
      routeLists.say(routes)
      return false
    case .pointerShape(let shape):
      calls.pointerShape?(shape)
      return false
    case .actionOff(let off):
      calls.refused(off.action)
      return false
    case .things(let things):
      calls.things(.things(things))
      return false
    case .commands(let commands):
      calls.things(.commands(commands))
      return false
    case .appIcon(let icon):
      calls.things(.icon(ask: icon.ask, app: icon.app, SentPicture.icon(from: icon.png)))
      return false
    case .windowPicture(let picture):
      let window = SentPicture.window(from: picture.jpeg)
      calls.things(.picture(ask: picture.ask, window: picture.window, window))
      return false
    case .windowPlaced(let word):
      calls.things(.placed(word))
      return false
    case .thingNotOpened(let word):
      calls.things(.notOpened(word))
      return false
    case .focus(let focus):
      calls.focus?(focus)
      return false
    case .keyRepeatPace(let pace):
      calls.keyRepeat?(pace)
      return false
    // Pairing ends before the session starts, a probe, a welcome, the tailnet's Macs, sound and the word that files
    // are kept were taken by the reader, and what only a viewer sends was refused there.
    case .hello, .welcome, .pairCommit, .pairValue, .pairReveal, .pairResult, .pairInvite, .inviteSpent, .viewport,
      .keyFrameRequest, .frameCap, .beat, .focusWanted, .tailnetWanted, .tailnetMacs, .keyRepeatWanted,
      .clockProbe, .soundWanted, .sound, .soundReady, .keepsSentFiles, .keepsSentFilesWanted, .thingsWanted,
      .appIconWanted, .windowPictureWanted:
      break
    }
    return true
  }

  // A clock reply: the link answers, the clocks are aligned by it, and it sets the transfers' pace.
  private func replied(_ reply: ClockReply) {
    let sample = ClockSample(reply, back: now())
    // The replies a silence held up are read first, ahead of what the Mac said meanwhile, as that its focus moved: the
    // silence ends with one that came as quickly as ever, or on a slow link at the next check.
    if sample.roundTrip < Self.silenceCheck {
      watching?.answers()
    } else if watching?.silent == false, liveness.pauses(at: elapsed()) {
      watching?.repliesLate = true
    }
    if let line = liveness.replied(at: elapsed(), arrived: framesArrived.load(ordering: .relaxed)) {
      Log.viewing.notice("\(line, privacy: .public)")
      healthAsks.say(true)
    }
    clocks.add(sample)
    measure.replied(roundTrip: sample.roundTrip, offset: clocks.offset)
    transfers?.heard(sample.roundTrip, at: sample.back)
    // Shown only in the stats: while they are hidden it changes nothing on screen, so it isn't published.
    if asks.withLock({ $0.showsStats }) {
      watching?.roundTrip = clocks.roundTrip.map(Self.wholeMilliseconds)
    }
  }

  // The round trip as shown: in whole milliseconds, so a clock reply every 50 ms changes it only when it moves.
  private static func wholeMilliseconds(_ duration: Duration) -> Duration {
    let milliseconds = duration / .milliseconds(1)
    return .milliseconds(milliseconds.rounded())
  }

  nonisolated func probe(_ link: Link) async throws(LinkError) {
    var id: UInt32 = 0
    repeat {
      id &+= 1
      try await link.control.send(.clockProbe(ClockProbe(id: id, sent: now())))
    } while (try? await clock.sleep(for: Self.probeInterval)) != nil
  }
}
