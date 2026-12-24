import EchoFront
import EchoHost
import EchoLink
import EchoUI
import SwiftUI

/// The introduction in the main window: what the person does on its pages, the looks its last page makes, the sheet
/// that pairs an iPhone or iPad from it, and what follows as it ends.
extension MainController {
  /// What its page draws from; nil while none shows.
  var introductionFacts: MacIntroductionFacts? {
    guard let step = preferences.shared.introduction.step else {
      return nil
    }
    return MacIntroductionFacts(
      step: step,
      picked: session.shares,
      hasChosen: preferences.sharingChosen,
      shares: preferences.shareThisMac,
      sharingWaits: echo.sharingWaits,
      isBack: session.isBack,
      asked: session.asked,
      macOS: configuration.macOS,
      problem: echo.problem,
      directory: echo.directory,
      lastLook: echo.search.lastLook?.browse,
      hasTailscale: configuration.hasTailscale,
      pairCode: code,
      request: echo.host.request,
      choice: echo.prompt,
      left: codeLeft
    )
  }

  /// Does what the person did on its page, or in the sidebar to finish it.
  ///
  /// - Parameter event: What they did.
  func introduce(_ event: IntroductionEvent) {
    switch event {
    case .next:
      goOn()
    case .back:
      preferences.shared.introduction.back()
    case .skip:
      preferences.shared.introduction.skip()
      finishIfSetUp()
    case .resume:
      session.sidebar = session.sidebar.dismissed()
      preferences.shared.introduction.resume()
    case .share(let on):
      session.shares = on
    case .settings(let event):
      set(event)
    case .otherWays, .openSystemSettings:
      // iOS's alone.
      break
    }
  }

  /// Echo opened again on the page it was left on, as Screen Recording asks: the page of permissions says so.
  func cameBack() {
    session.isBack = preferences.shared.introduction.step == .allow
  }

  /// The person asked to add a Mac, with the window in front: the pair page, or the introduction's page that shows.
  func addMac() {
    if !preferences.isIntroducing {
      send(.select(.add))
    }
  }

  /// Makes the window's own sheet that pairs an iPhone or iPad.
  ///
  /// - Parameters:
  ///   - sheet: The sheet's window, over this one.
  ///   - sharing: This Mac's sharing.
  ///   - hidden: Echo's windows the picture this Mac shares leaves out.
  func makePairCode(on sheet: PairCodeSheet, sharing: PairCodeSharing, hidden: HiddenWindows) {
    pairCode = PairCodeController(
      sharing: sharing,
      hidden: hidden,
      sheet: sheet,
      press: AllowPress(echo: echo),
      pause: clock.pause
    ) { [weak self] in
      self?.codeLeft = self?.pairCode?.left ?? .zero
    } changed: { [weak self] in
      self?.code = self?.pairCode?.session
      self?.codeLeft = self?.pairCode?.left ?? .zero
    }
  }

  /// Follows the introduction for the window's life.
  func followIntroduction() {
    let place = follow { [weak self] in
      self?.place
    } apply: { [weak self] in
      self?.placeChanged($0)
    }
    let look = follow { [weak self] in
      self?.look
    } apply: { [weak self] in
      self?.lookChanged($0)
    }
    introduction.followings = [place, look]
  }

  // The main button. What this Mac is for is chosen only here: said once even when it changes nothing, so the page
  // shows it from then on. While an update hands sharing over it would be dropped, so the page waits.
  private func goOn() {
    if let facts = introductionFacts, facts.step == .use {
      guard !echo.handingOver else {
        return
      }
      if facts.use != facts.shares || !facts.hasChosen {
        echo.send(.share(facts.use, later: true))
      }
    }
    preferences.shared.introduction.next()
  }

  // A row of Settings on the page. The sheet is this window's own; the rest is the app's, as from Settings.
  private func set(_ event: SettingsEvent) {
    switch event {
    case .showPairCode:
      pairCode?.ask()
    case .closePairCode:
      pairCode?.close()
    case .answerScan(let answer):
      pairCode?.answer(answer)
    case .share(true):
      settings(event)
      pairCode?.startOver()
    case .allow(let id):
      if let permission = Permission(rawValue: id), session.asked.ask(for: permission, at: clock.now()) {
        settings(event)
      }
    default:
      settings(event)
    }
  }

  // Whether nothing is left to set up: a Mac let this one in, or the introduction was skipped and the person shared
  // this Mac or paired from Echo itself.
  private var isSetUp: Bool {
    let introduction = preferences.shared.introduction
    if introduction.offersFinishing {
      return preferences.shareThisMac || echo.knownMacs?.isEmpty == false
    }
    return introduction.step != nil && visit?.endsIntroduction == true
  }

  private func finishIfSetUp() {
    if isSetUp {
      preferences.shared.introduction.finish()
    }
  }

  // Whether any visit is open, one that hasn't drawn yet too.
  private var isVisiting: Bool {
    visit != nil || echo.viewer?.visit.visiting != nil
  }

  private var place: IntroductionWatch.Place {
    let progress = preferences.shared.introduction
    return IntroductionWatch.Place(
      step: progress.step,
      isOver: progress.isOver,
      isSetUp: isSetUp,
      isVisiting: isVisiting,
      paired: Set(echo.macs.map(\.key)),
      allowed: Set(permissions.states.filter(\.value).keys),
      guide: preferences.guideMark,
      sharingWaits: echo.sharingWaits
    )
  }

  // The page changed, a visit began or ended, a permission was turned on or the guide went on to one, or something was
  // paired: the sheet with a code goes, what the page left kept goes with it, and as the introduction ends sharing that
  // still waited starts, and the window does what it does as it opens.
  private func placeChanged(_ place: IntroductionWatch.Place?) {
    let last = introduction.place
    introduction.place = place
    finishIfSetUp()
    guard let place, let last, place != last else {
      return
    }
    let turned = place.step != last.step
    let opens = place.isVisiting && !last.isVisiting
    if turned || opens || !place.paired.isSubset(of: last.paired) {
      pairCode?.close()
    }
    session.asked.follow(on: place.step, guided: place.guide?.permission, allowed: place.allowed)
    if turned {
      session.shares = nil
      session.isBack = false
    }
    if last.sharingWaits, !place.sharingWaits {
      echo.startChosenSharing()
    }
    if turned || (place.step != nil && place.isVisiting != last.isVisiting) {
      AccessibilityNotification.ScreenChanged()
        .post()
    }
    if place.isOver, !last.isOver, isOpen, !place.isVisiting {
      echo.lookForMacs()
      checkUpdates()
    }
  }

  // What the last page's looks go by; nil on any other page. Whether its list has a row is asked of the Macs known: the
  // window's own state would be made again for it at every change it draws from.
  private var look: IntroductionLook? {
    guard preferences.shared.introduction.step == .add else {
      return nil
    }
    let directory = echo.directory
    let macs = IntroductionMacs(directory, listed: directory.listed, shares: preferences.shareThisMac)
    return IntroductionLook(
      onLastPage: true,
      inFront: isKey && !presence.isAway,
      visiting: isVisiting,
      looking: echo.isLooking,
      found: !macs.isEmpty && !macs.hasSilent,
      lookedHere: lookedHere,
      last: echo.search.lastLook?.browse
    )
  }

  // As the page comes, and as Echo comes back in front on it, the looks start afresh, so what changed meanwhile is
  // seen. One still under way is stopped: the first listens for up to 20 s and can't tell an unanswered Local Network
  // question from Don't Allow, which the next one knows at once. One is stopped on Back too, but goes on as the
  // introduction ends, as the window looks then.
  private func lookChanged(_ look: IntroductionLook?) {
    let last = introduction.look
    introduction.look = look
    var look = look
    if look?.inFront == true, last?.inFront != true {
      echo.search.stop()
      lookedHere = false
      look = self.look
    } else if look == nil, last != nil, !preferences.shared.introduction.isOver {
      echo.search.stop()
    }
    waitToLook(look?.wait)
  }

  // Only a new answer starts a wait over: what the rule reads changes far more often than what it says. Sharing that
  // waits starts with the look, as macOS asks its Local Network question for either; left before that, it still waits.
  private func waitToLook(_ wait: Duration?) {
    guard wait != introduction.wait else {
      return
    }
    introduction.waiting?.cancel()
    introduction.waiting = nil
    introduction.wait = wait
    guard let wait else {
      return
    }
    // Unstructured: the wait before one look, cancelled as the rule's answer changes, as on leaving the page.
    introduction.waiting = Task { [weak self, pause = clock.pause] in
      guard (try? await pause(wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      self.introduction.wait = nil
      self.lookedHere = true
      self.echo.startChosenSharing()
      self.echo.lookForMacs(asked: true)
    }
  }
}
