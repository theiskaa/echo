import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoUI
import SwiftUI

/// The life of the sheet that pairs an iPhone or iPad, over Settings: the sheet is left out of the picture this Mac
/// shares before any code draws in it, a new code shows every 30 seconds, and once a device scanned one the sheet asks
/// whether to allow it, by the prompt's own rule. Closing the sheet, locking the screen or closing Settings ends every
/// code.
final class PairCodeController {
  // How often, and how many times, the sheet's window is looked for once the sheet is asked for: SwiftUI brings it
  // up a turn or more later. Not measured; two seconds bound a sheet that never comes.
  private static let lookEvery = Duration.milliseconds(20)
  private static let looks = 100
  // The countdown shows whole seconds.
  private static let tick = Duration.seconds(1)
  // How long the sheet's window stays out of the picture when macOS never says the sheet ended.
  private static let goneWithin = Duration.seconds(2)

  private let echo: EchoController
  private let hidden: HiddenWindows
  private let presence: Presence
  private let window: NSWindow
  private let changed: () -> Void
  private let press: AllowPress
  /// What the sheet keeps while it is up or going away; nil otherwise.
  private(set) var session: PairCodeSession?
  private var following: Following?
  // The wait for the sheet to be out of the picture, and, after it, each code with its half minute.
  private var leavingOut: Task<Void, Never>?
  private var showing: Task<Void, Never>?
  private var counting: Task<Void, Never>?
  private var going: Task<Void, Never>?
  private var ended: (any NSObjectProtocol)?
  // The sheet's window while it is left out of the picture.
  private var leftOut: Int?
  private var asking: String?
  // Whether the sheet was asked for while the last one still went away: it comes up once that has ended.
  private var wanted = false

  /// Creates the controller, with no sheet up.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - hidden: Where windows are left out of the picture this Mac shares.
  ///   - presence: Whether the person is at this Mac.
  ///   - window: Settings' window, which the sheet shows over.
  ///   - changed: Draws Settings again.
  init(echo: EchoController, hidden: HiddenWindows, presence: Presence, window: NSWindow, changed: @escaping () -> Void)
  {
    self.echo = echo
    self.hidden = hidden
    self.presence = presence
    self.window = window
    self.changed = changed
    press = AllowPress(echo: echo)
  }

  /// Does what the person asked of the sheet.
  ///
  /// - Parameter event: Show Code, Done, Allow or Don't Allow.
  func handle(_ event: SettingsEvent) {
    switch event {
    case .showPairCode:
      show(fromSheet: session?.isShown == true)
    case .closePairCode:
      close()
    case .allowScan:
      guard let request = SettingsPresenter.scan(echo.host.request), let sheet = window.attachedSheet else {
        return
      }
      // Read while AppKit is still handling the click or key that ran the action, if one did.
      press.allow(request, from: PressOrigin.now(in: sheet))
    case .denyScan:
      if let request = SettingsPresenter.scan(echo.host.request) {
        press.deny(request)
      }
    default:
      break
    }
  }

  /// The time left to answer the device that scanned a code, counted on the clock Allow is judged by, from when the
  /// sheet began to ask.
  var left: Duration {
    let scan = SettingsPresenter.scan(echo.host.request)
    let asked = scan.map { press.upFor($0) } ?? .zero
    return Admission.decisionWindow - asked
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
      wanted = true
    case .again:
      session?.stopped = false
      session?.trouble = nil
      session?.shown = 0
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
    session.isShown = false
    session.code = nil
    self.session = session
    stopWork()
    echo.endInvites()
    changed()
    // Back in the picture once the sheet has gone from the screen, which by now shows no code.
    guard leftOut != nil, window.attachedSheet != nil else {
      gone()
      return
    }
    ended = NotificationCenter.default.addObserver(
      forName: NSWindow.didEndSheetNotification,
      object: window,
      queue: .main
    ) { [weak self] _ in
      MainActor.assumeIsolated { self?.gone() }
    }
    // Unstructured: the wait for a sheet whose end macOS never told; cancelled once it is told, or the sheet opens
    // again.
    going = Task { [weak self] in
      guard (try? await Task.sleep(for: Self.goneWithin)) != nil, !Task.isCancelled else {
        return
      }
      self?.gone()
    }
  }

  /// Settings' window closes: the sheet goes with it, and its window comes back into the picture only once it has
  /// gone from the screen.
  func windowClosed() {
    wanted = false
    close()
  }

  // Only with no sheet on the window: the one found next is then this one's own, never the last one's still going.
  private func open() {
    guard session == nil, window.attachedSheet == nil else {
      return
    }
    session = PairCodeSession()
    changed()
    following = follow { [echo, presence] in
      (echo.sharing, SettingsPresenter.scan(echo.host.request), presence.isAway)
    } apply: { [weak self] _, request, away in
      self?.factsChanged(asking: request, away: away)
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
    session?.leftOut == true
      && PairCodeRule.mayDraw(leftOut: leftOut, attached: window.attachedSheet?.windowNumber)
  }

  // The sheet's window is left out of the picture, and only once every picture running has left it out may a code
  // show. A sheet that never came, or couldn't be left out, shows none.
  private func leaveOut() {
    leavingOut?.cancel()
    // Unstructured: the sheet's own wait, cancelled as the sheet closes or asks again.
    leavingOut = Task { [weak self] in
      guard let self, let sheet = await self.sheet() else {
        self?.fail(.inPicture)
        return
      }
      // For capture paths that still honour it; Echo's own picture is what the wait below is for.
      sheet.sharingType = .none
      if let last = self.leftOut, last != sheet.windowNumber {
        self.hidden.unhide(last)
      }
      self.leftOut = sheet.windowNumber
      self.hidden.hide(sheet.windowNumber)
      guard await self.hidden.whenLeftOut(sheet.windowNumber), !Task.isCancelled else {
        self.fail(.inPicture)
        return
      }
      self.session?.leftOut = true
      self.advance(due: true)
    }
  }

  private func sheet() async -> NSWindow? {
    for _ in 0..<Self.looks {
      if let sheet = window.attachedSheet, sheet.windowNumber > 0 {
        return sheet
      }
      guard (try? await Task.sleep(for: Self.lookEvery)) != nil else {
        return nil
      }
    }
    return nil
  }

  private func fail(_ trouble: PairCodeSession.Trouble) {
    guard !Task.isCancelled, session?.isShown == true else {
      return
    }
    session?.trouble = trouble
    session?.code = nil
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
      sharing: echo.sharing,
      asking: asking != nil,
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
      self.session?.code = nil
      self.session?.stopped = step == .stop
      changed()
    }
  }

  private func showCode() {
    showing?.cancel()
    // Unstructured: one code and its half minute, cancelled as the sheet closes, hides its code or asks again.
    showing = Task { [weak self, echo] in
      let invite = await echo.newInvite()
      guard let self, !Task.isCancelled, self.session?.isShown == true else {
        return
      }
      guard self.isLeftOut else {
        self.session?.leftOut = false
        self.fail(.inPicture)
        return
      }
      guard let invite, let code = QRModules.make(invite.text) else {
        self.fail(.nowhere)
        return
      }
      self.session?.code = code
      self.session?.hasRoute = invite.route != nil
      self.session?.shown += 1
      self.changed()
      guard (try? await Task.sleep(for: PairCodeRule.every)) != nil, !Task.isCancelled else {
        return
      }
      self.advance(due: true)
    }
  }

  private func factsChanged(asking request: PairingRequest?, away: Bool) {
    guard session?.isShown == true else {
      return
    }
    // The person left this Mac, as when its screen locks: nobody is there to scan or to allow.
    guard !away else {
      close()
      return
    }
    let was = asking
    asking = request?.id
    if let request, press.shows(request) {
      AccessibilityNotification.Announcement(PairCodeWords.allow(ApprovalPresenter.shown(request.name)))
        .post()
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
    counting = Task { [weak self] in
      while (try? await Task.sleep(for: Self.tick)) != nil, !Task.isCancelled {
        self?.changed()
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
    asking = nil
  }

  // The sheet has gone from the screen: its window is back in the picture, and nothing of it is kept.
  private func gone() {
    going?.cancel()
    going = nil
    if let ended {
      NotificationCenter.default.removeObserver(ended)
    }
    ended = nil
    if let leftOut {
      hidden.unhide(leftOut)
    }
    leftOut = nil
    guard let session, !session.isShown else {
      return
    }
    self.session = nil
    changed()
    // Asked for while this one went away: it comes up now, unless a sheet is somehow still on the window.
    if wanted {
      wanted = false
      open()
    }
  }
}
