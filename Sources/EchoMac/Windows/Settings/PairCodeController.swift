import EchoFront
import EchoHost
import EchoLink
import EchoUI

/// The life of the sheet that pairs an iPhone or iPad, over Settings or the introduction: the sheet is left out of the
/// picture this Mac shares before any code draws in it, a new code shows every 30 seconds, and once a device scanned
/// one the sheet asks whether to allow it, by the prompt's own rule. Closing the sheet, locking the screen or closing
/// the window under it ends every code.
final class PairCodeController {
  /// How often the sheet's window is looked for once the sheet is asked for: SwiftUI brings it up a turn or more
  /// later. Not measured; with ``looks``, two seconds bound a sheet that never comes.
  static let lookEvery = Duration.milliseconds(20)
  /// How many times the sheet's window is looked for.
  static let looks = 100
  /// How many waits the picture this Mac shares is given to leave the sheet's window out. A running picture always
  /// ends by leaving it out or by stopping, but its listings and its filter can take longer than one wait, and a start
  /// alone is given ten seconds. Not measured: five waits of three seconds cover that start and its looks after it.
  static let leftOutWaits = 5
  /// The countdown shows whole seconds.
  static let tick = Duration.seconds(1)
  /// How long the sheet's window stays out of the picture when macOS never says the sheet ended.
  static let goneWithin = Duration.seconds(2)

  private let sharing: PairCodeSharing
  private let hidden: HiddenWindows
  private let sheet: PairCodeSheet
  private let press: AllowPress
  private let pause: (Duration) async throws -> Void
  private let counted: () -> Void
  private let changed: () -> Void
  /// What the sheet keeps while it is up or going away; nil otherwise.
  private(set) var session: PairCodeSession?
  private var following: Following?
  // The wait for the sheet to be out of the picture, and, after it, each code with its half minute.
  private var leavingOut: Task<Void, Never>?
  private(set) var showing: Task<Void, Never>?
  private var counting: Task<Void, Never>?
  private let going: Hold
  private var stopWaitingForEnd: (() -> Void)?
  // Called as the sheet comes up.
  private var opening: () -> Void = {}

  /// Creates the controller, with no sheet up.
  ///
  /// - Parameters:
  ///   - sharing: This Mac's sharing, its invites and who waits for Allow.
  ///   - hidden: Where windows are left out of the picture this Mac shares.
  ///   - sheet: The sheet's window, as AppKit has it over the window it is on.
  ///   - press: What a press on Allow does.
  ///   - pause: Waits for a while, or throws once cancelled.
  ///   - counted: Draws the time left to answer a device that scanned a code again, a second later.
  ///   - changed: Draws the window under the sheet again.
  init(
    sharing: PairCodeSharing,
    hidden: HiddenWindows,
    sheet: PairCodeSheet,
    press: AllowPress,
    pause: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
    counted: @escaping () -> Void,
    changed: @escaping () -> Void
  ) {
    self.sharing = sharing
    self.hidden = hidden
    self.sheet = sheet
    self.press = press
    self.pause = pause
    going = Hold(pause: pause)
    self.counted = counted
    self.changed = changed
  }

  /// The person asked for a code: in Settings, in the menu bar panel, on the introduction's page, or with the sheet's
  /// own button while the sheet is up, the only place it can be asked then.
  func ask() {
    show(fromSheet: session?.isShown == true)
  }

  /// The person turned sharing on, or tried it again, with the sheet's own button: a sheet that stopped, or couldn't
  /// show a code, starts over with it. With no sheet up, nothing does.
  func startOver() {
    if session?.isShown == true {
      ask()
    }
  }

  /// Keeps this sheet and another's from being up at once: each closes the other as it comes up, so the code shown is
  /// always of the sheet in front, and a device that scanned one is asked about in one place.
  ///
  /// - Parameter other: The other window's.
  func takesTurns(with other: PairCodeController) {
    opening = { [weak other] in other?.close() }
    other.opening = { [weak self] in self?.close() }
  }

  /// What the person did with the question about the device that scanned a code and waits.
  ///
  /// - Parameter answer: What they did.
  func answer(_ answer: ApprovalEvent) {
    switch answer {
    case .allow: allow()
    case .deny: deny()
    case .letHear(let on): letHear(on)
    case .letUnlock(let on): letUnlock(on)
    case .letControl, .remember:
      // Never asked on the sheet: a device that scanned may what new Macs may, and is always remembered.
      break
    }
  }

  // Allow, for the device that scanned a code and waits.
  private func allow() {
    // The press is read while AppKit is still handling the click or key that ran the action, if one did.
    guard let request = sharing.asking(), let origin = sheet.pressOrigin() else {
      return
    }
    press.allow(request, from: origin)
  }

  // Whether that device may hear this Mac: counted as a choice beside Allow, as Unlock is.
  private func letHear(_ on: Bool) {
    guard sharing.asking() != nil, let origin = sheet.pressOrigin() else {
      return
    }
    press.choiceChanged(by: origin)
    sharing.letHear(on)
  }

  // Whether that device may unlock this Mac: counted as a choice beside Allow, so one changed other than by the
  // person's own click or key has macOS confirm the owner before Allow lets the device in.
  private func letUnlock(_ on: Bool) {
    guard sharing.asking() != nil, let origin = sheet.pressOrigin() else {
      return
    }
    press.choiceChanged(by: origin)
    sharing.letUnlock(on)
  }

  // Don't Allow, for that device.
  private func deny() {
    if let request = sharing.asking() {
      press.deny(request)
    }
  }

  /// The time left to answer the device that scanned a code, counted on the clock Allow is judged by, from when the
  /// sheet began to ask.
  var left: Duration {
    let shownFor = sharing.asking()
      .map { press.upFor($0) }
    return AllowRule.left(after: shownFor ?? .zero)
  }

  /// Brings the sheet up. One already up stays as it is, and only its own button starts it over, once it stopped or
  /// couldn't show a code.
  ///
  /// - Parameter fromSheet: Whether the sheet's own button asked.
  func show(fromSheet: Bool = false) {
    switch PairCodeRule.ask(session, fromSheet: fromSheet) {
    case .open:
      open()
    case .openOnceGone:
      session?.wanted = true
    case .again:
      session?.startOver()
      changed()
      if session?.leftOut == true {
        advance(due: true)
      } else {
        leaveOut()
      }
    case .nothing:
      break
    }
  }

  /// Closes the sheet: every code ends at once, and a device that scanned one and waits is told no.
  func close() {
    guard var session, session.isShown else {
      return
    }
    session.close()
    self.session = session
    stopWork()
    sharing.endInvites()
    changed()
    // Back in the picture once the sheet has gone from the screen, which by now shows no code.
    guard session.window != nil, sheet.attached() != nil else {
      gone()
      return
    }
    stopWaitingForEnd = sheet.whenEnded { [weak self] in
      self?.gone()
    }
    // The wait for a sheet whose end macOS never told; stopped once it is told, or the sheet opens again.
    going.start(for: Self.goneWithin) { [weak self] in
      self?.gone()
    }
  }

  /// The window under the sheet closes: the sheet goes with it, and its window comes back into the picture only once
  /// it has gone from the screen.
  func windowClosed() {
    session?.wanted = false
    close()
  }

  // Only with no sheet on the window: the one found next is then this one's own, never the last one's still going.
  private func open() {
    guard session == nil, sheet.attached() == nil else {
      return
    }
    opening()
    sharing.start()
    session = PairCodeSession()
    changed()
    following = follow { [sharing] in
      (sharing.takesCodes, sharing.asking(), sharing.isAway(), sharing.isFull())
    } apply: { [weak self] _, request, away, full in
      self?.factsChanged(asking: request, away: away, full: full)
    }
    // Closed as it began to follow, as with the person away: that following is stopped here, where it is first held.
    guard session?.isShown == true else {
      following?.stop()
      following = nil
      return
    }
    leaveOut()
  }

  // Whether the sheet up now is the one whose window was left out: only in it may a code draw.
  private var isLeftOut: Bool {
    session?.leftOut == true && PairCodeRule.mayDraw(leftOut: session?.window, attached: sheet.attached())
  }

  // The sheet's window is left out of the picture, and only once every picture running has left it out may a code
  // show. A sheet that never came, or couldn't be left out, shows none.
  private func leaveOut() {
    leavingOut?.cancel()
    // Unstructured: the sheet's own wait, cancelled as the sheet closes or asks again.
    leavingOut = Task { [weak self] in
      // A wait cancelled as its sheet came leaves nothing out: whoever cancelled it has the sheet from there.
      guard let self, let number = await self.sheetNumber(), !Task.isCancelled else {
        self?.fail(.inPicture)
        return
      }
      // For capture paths that still honour it; Echo's own picture is what the wait below is for.
      self.sheet.conceal()
      if let last = self.session?.window, last != number {
        self.hidden.unhide(last)
      }
      self.session?.window = number
      self.hidden.hide(number)
      var leftOut = false
      for _ in 0..<Self.leftOutWaits where !leftOut && !Task.isCancelled {
        leftOut = await self.hidden.whenLeftOut(number)
      }
      guard leftOut, !Task.isCancelled else {
        self.fail(.inPicture)
        return
      }
      self.session?.leftOut = true
      self.advance(due: true)
    }
  }

  private func sheetNumber() async -> Int? {
    for _ in 0..<Self.looks {
      if let number = sheet.attached(), number > 0 {
        return number
      }
      guard (try? await pause(Self.lookEvery)) != nil else {
        return nil
      }
    }
    return nil
  }

  private func fail(_ trouble: PairCodeSession.Trouble) {
    guard !Task.isCancelled, session?.fail(trouble) == true else {
      return
    }
    changed()
  }

  // The rule is asked what the sheet does next: as the sheet is left out, as a code's half minute ends, and as
  // sharing or a device's request changes.
  private func advance(due: Bool) {
    guard let session, session.isShown, session.trouble == nil else {
      return
    }
    // The sheet up is no longer the one that was left out: nothing draws in it until it is waited out itself.
    guard !session.leftOut || isLeftOut else {
      self.session?.leftOut = false
      fail(.inPicture)
      return
    }
    let step = PairCodeRule.next(
      leftOut: session.leftOut,
      sharing: sharing.takesCodes,
      asking: session.asking != nil,
      stopped: session.stopped,
      shown: session.shown,
      due: due || session.code == nil
    )
    switch step {
    case .keep:
      break
    case .show:
      showCode()
    case .hide, .stop:
      showing?.cancel()
      self.session?.hide(stopping: step == .stop)
      changed()
    }
  }

  private func showCode() {
    showing?.cancel()
    // Unstructured: one code and its half minute, cancelled as the sheet closes, hides its code or asks again.
    showing = Task { [weak self, sharing, pause] in
      let invite = await sharing.newInvite()
      guard !Task.isCancelled else {
        return
      }
      let code: QRModules? = if let invite { await QRModules.make(invite.text) } else { nil }
      guard let self, !Task.isCancelled, self.session?.isShown == true else {
        return
      }
      guard self.isLeftOut else {
        self.session?.leftOut = false
        self.fail(.inPicture)
        return
      }
      guard let invite, let code else {
        self.fail(.nowhere)
        return
      }
      self.session?.show(code, hasRoute: invite.route != nil)
      self.changed()
      guard (try? await pause(PairCodeRule.every)) != nil, !Task.isCancelled else {
        return
      }
      self.advance(due: true)
    }
  }

  private func factsChanged(asking request: PairingRequest?, away: Bool, full: Bool) {
    guard session?.isShown == true else {
      return
    }
    // The person left this Mac, as when its screen locks: nobody is there to scan or to allow.
    guard !away else {
      close()
      return
    }
    // No device is let in any more: the code showing goes, and the sheet says why.
    guard !full else {
      showing?.cancel()
      fail(.full)
      return
    }
    let was = session?.asking
    session?.asking = request?.id
    if let request, press.shows(request) {
      sheet.announce(ApprovalWords.title(ApprovalPresenter.shown(request.name)))
      count()
    }
    if request == nil, was != nil {
      counting?.cancel()
      press.stop()
      // Allowed, the device is in and the sheet's work is done; otherwise a new code shows.
      guard !press.allowed else {
        close()
        return
      }
    }
    advance(due: false)
  }

  // The time left to answer is drawn again each second while a device waits.
  private func count() {
    counting?.cancel()
    // Unstructured: the countdown's redraws, cancelled as the request goes or the sheet closes.
    counting = Task { [weak self, pause] in
      while (try? await pause(Self.tick)) != nil, !Task.isCancelled {
        self?.counted()
      }
    }
  }

  private func stopWork() {
    leavingOut?.cancel()
    leavingOut = nil
    showing?.cancel()
    showing = nil
    counting?.cancel()
    counting = nil
    following?.stop()
    following = nil
    press.stop()
  }

  // The sheet has gone from the screen: its window is back in the picture, and nothing of it is kept.
  private func gone() {
    going.stop()
    stopWaitingForEnd?()
    stopWaitingForEnd = nil
    if let window = session?.window {
      hidden.unhide(window)
    }
    session?.window = nil
    guard let session, !session.isShown else {
      return
    }
    self.session = nil
    changed()
    // Asked for while this one went away: it comes up now, unless a sheet is somehow still on the window.
    if session.wanted {
      open()
    }
  }
}
