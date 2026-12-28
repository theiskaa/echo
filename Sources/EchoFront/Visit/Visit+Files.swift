import EchoLink
import EchoViewer
import EchoWire

/// A visit's files and input: made fresh for it, and let go a moment after it, so a late copy still lands.
extension Visit {
  // A visit's files, what it brings here and its input, made fresh for it, so a visit opened again or paired again
  // never sends on a closed queue, and what one brings lands only while it is the visit shown. Input reaches only the
  // files it was made with, so a late send from one left behind never reaches the next.
  func beginFilesAndInput() {
    guard let opening = state.opened?.opening else {
      return
    }
    // What comes is written through this visit's own input, judged by its own let goes, even once it was left.
    let owner = InputOwner()
    let macs = state.macs(front.facts())
    let bringing = Bringing(folder: front.arriving(macs.name), alone: front.bringAlone) {
      [weak self] files, since, claim in
      await self?.place(files, since: since, from: opening, through: owner.input, claim: claim) ?? .withdrawn
    }
    let files = VisitFiles(
      takesDrops: { [weak self] in
        guard let shown = self?.shown else {
          return false
        }
        return InputRoute.reaches(shown.chrome)
      },
      takesOnDrop: { [weak self] in self?.takesForFiles ?? false },
      take: { [weak self] in self?.takeForFiles() },
      controlled: { [weak self] in self?.controlHolds() ?? { false } },
      place: { [weak self] in self?.state.place },
      aimed: { [weak self] in self?.state.stillAimed(at: $0) ?? false },
      holdsFailed: macs.here.sendsAgain,
      bringing: bringing,
      clock: clock,
      input: { transfers, fetches in makeInput(pasting: transfers, lettingGo: fetches) },
      changed: { [weak self] in self?.redraw() }
    )
    files.covered = covered
    files.isKey = isKey
    self.files = files
    input = files.input
    owner.input = files.input
    announcing = CardAnnouncing()
  }

  // The visit's input, which sends only while it is the newest made.
  private func makeInput(pasting transfers: Transfers, lettingGo fetches: Fetches) -> VisitInput {
    let made = state.beginInput()
    return VisitInput(
      clipboard: front.clipboard(),
      pasting: { [weak self] in VisitFiles.paste($0, on: transfers, kept: self?.keepsSent ?? false) },
      dropPastes: { transfers.dropPastes() },
      missed: { [weak self] miss in
        guard let self, self.state.sends(input: made) else {
          return
        }
        let macs = self.state.macs(self.front.facts())
        self.say(ViewerWords.pasteMissedLine(miss, here: macs.here, mac: macs.name.inSentence))
      },
      sendRepeat: { [weak self] key in
        guard let self, self.state.sends(input: made) else {
          return
        }
        self.session?.sendRepeat(key)
      },
      endMoves: { [weak self] in
        guard let self, self.state.sends(input: made) else {
          return
        }
        self.session?.movesEnded()
      },
      lettingGo: { [weak self] asked, count in
        // The clipboard's count as each let go goes, which tells a copy made here after it, or between two.
        guard let self, self.state.sends(input: made) else {
          return
        }
        fetches.letGo(since: count, asked: asked)
      },
      aim: { [weak self] message in self?.aim(message) },
      typesLate: { [weak self] in self?.state.watched?.typesLate ?? false },
      repliesLate: { [weak self] in self?.state.watched?.repliesLate ?? false },
      send: { [weak self] message in
        guard let self, self.state.sends(input: made) else {
          return
        }
        self.session?.send(message)
      }
    )
  }

  // Whether files sent from a picker or pasted go to be kept in the Mac's Downloads, as the person chose now.
  private var keepsSent: Bool {
    front.facts().sentFiles.keeps
  }

  /// How files picked now go (``SendRule``): saved, placed, placed once control is taken, or not at all; nil with no
  /// visit under way.
  package var sendRoute: SendRule? {
    paletteStanding.map { standing in
      SendRule.route(standing, sent: front.facts().sentFiles)
    }
  }

  /// Takes control to place files picked or dropped while watching, as ``takeControl(for:)`` does.
  ///
  /// - Returns: Whether control still holds as they go: the same visit, controlled without a break since now; nil
  ///   where control couldn't be taken.
  package func takeForFiles() -> (@MainActor @Sendable () -> Bool)? {
    guard takeControl(for: .files), state.opened != nil else {
      return nil
    }
    return controlHolds()
  }

  // Whether control holds as files placed now go: the same visit, controlled without a break since now. A reconnect
  // breaks nothing, nor does leaving Echo for a moment: the control the person had comes back with its picture.
  private func controlHolds() -> @MainActor @Sendable () -> Bool {
    guard let opening = state.opened?.opening else {
      return { false }
    }
    let switches = state.switches
    return { [weak self] in
      guard let state = self?.state else {
        return false
      }
      return state.opened?.opening == opening && state.switches == switches && state.chosen == .controlling
    }
  }

  // Whether files let go on the picture while watching take control first: on an iPad or iPhone, where touches stay
  // there while watching, and only while the person could take control by hand now. A Mac drops nothing so.
  private var takesForFiles: Bool {
    TakeReason.takes(on: front.facts().here) && paletteStanding == .watching
  }

  // A move, a click or a scroll is aimed at the place of the picture shown, which the Mac posts only while its input
  // goes there; one that lands goes only while it lands on a picture of the display asked for. What lets go, a button
  // going up or a scroll or its coasting ending, goes always, so nothing stays held there.
  private func aim(_ message: InputMessage) -> InputMessage? {
    guard message.place != nil else {
      return message
    }
    guard message.releases || state.placesInput else {
      return nil
    }
    return message.placed(state.watched?.stream?.place ?? 0)
  }

  /// Where a place on the picture lands now (``DisplayPlace``): the display drawn and how many times another was
  /// chosen; nil while input that lands at a place doesn't go.
  package var place: DisplayPlace? {
    state.place
  }

  /// The person asked for what the other Mac copied: a let go goes now, and what it offers after comes without Bring,
  /// files and a picture alike, but for a picture larger than one is held. Only while controlling, as a visit only
  /// watched never takes what was copied there; a palette's bring takes control first (``bringCopied(heardSince:)``).
  package func bringCopied() {
    guard state.mode == .controlling else {
      return
    }
    input?.bring()
  }

  // The ended visit's files give way to fresh ones as it is opened again, its brought files kept until its last fetch
  // is done, as when a visit is left.
  func renewFilesAndInput() {
    files?.end()
    drain(files, sessions: nil, left: nil)
    beginFilesAndInput()
  }

  // Lets the files of a visit left go once a copy that came by itself as it was left has come, then its sessions, then
  // what it brought, so a late copy still lands.
  func drain(_ files: VisitFiles?, sessions: Task<Void, Never>?, left: Int?) {
    let (fetches, folder) = (files?.fetches, files?.folder)
    let held = fetches.map(ObjectIdentifier.init)
    fetches?.leave()
    if let held, let fetches {
      lettingGo[held] = fetches
    }
    let leftInput = files?.input
    startDrain(left: left) { [weak self, clock, clearing] in
      await Self.lastCopyCame(fetches, on: clock)
      sessions?.cancel()
      await sessions?.value
      await clearing.clear(folder)
      if let held {
        self?.lettingGo[held] = nil
      }
      // Its last copy has had its time: the input it was written through is let go, with what it holds, unless a
      // visit since took it up.
      if let self, let leftInput, self.input === leftInput, self.files == nil {
        self.input = nil
      }
    }
  }

  // Lets a paused visit's sessions go once a last copy has come. Its files stay, as after a drop: what is on its way
  // either way waits for the next session. Returns what does it, done once the link has closed; cancelled, it closes
  // it at once.
  func drainPaused(_ sessions: Task<Void, Never>?, left: Int?) -> Task<Void, Never> {
    let fetches = files?.fetches
    return startDrain(left: left) { [clock] in
      await Self.lastCopyCame(fetches, on: clock)
      // An offer still waiting for Bring ends with the session that made it: it goes unsaid, as once text is copied.
      fetches?.textCopied()
      sessions?.cancel()
      await sessions?.value
    }
  }

  // Lets go of a visit by `work`, kept until it is done, so leaving Echo can wait for it or cut it short.
  @discardableResult
  private func startDrain(left: Int?, _ work: @escaping @MainActor () async -> Void) -> Task<Void, Never> {
    lastDrain += 1
    let number = lastDrain
    // Unstructured: the old session ends a moment later, or once a copy that came by itself has come; a new visit
    // doesn't wait for it. Cancelled as Echo quits, as its time in the background runs out, or as a paused visit is
    // resumed.
    let drain = Task { [weak self] in
      await work()
      self?.drains[number] = nil
      self?.state.drained(left: left)
    }
    drains[number] = drain
    return drain
  }

  // Returns once a last copy made on the other Mac has had its time, and what is still coming from it settled or had
  // its own; at once where cancelled.
  private static func lastCopyCame(_ fetches: Fetches?, on clock: any Clock<Duration>) async {
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    try? await pause(LastCopyRule.copy)
    await within(LastCopyRule.fetch - LastCopyRule.copy, pause: pause) {
      await fetches?.settled()
    }
  }

  // What came from the other Mac goes on this device's clipboard only through the input of the visit it came in, from
  // that visit, or the one just left until the person takes control in the next, and only when nothing was copied here
  // since the clipboard read `since`, the clipboard can be written, and the fetch still claims its place. Decided at
  // once, at the moment of writing.
  private func place(
    _ files: ClipboardFiles,
    since: Int,
    from opening: Int,
    through input: VisitInput?,
    claim: () -> Bool
  ) -> ClipboardPlacing {
    guard state.writesCopy(from: opening), let input else {
      return .withdrawn
    }
    return input.write(files, since: since, claim: claim)
  }
}
