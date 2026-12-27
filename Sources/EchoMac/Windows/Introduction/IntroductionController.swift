import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Observation
import SwiftUI

/// The introduction in the main window: what the person does on its pages, the looks its last page makes, the sheet
/// that pairs an iPhone or iPad from it, and what follows as it ends.
@Observable
final class IntroductionController {
  /// Whether the window is key, as it says.
  var windowIsKey = false
  // The use picked for this Mac on the page for it, until the person leaves that page; nil until they pick one.
  private var shares: Bool?
  // Whether Echo reopened on the page of permissions, until the person leaves it.
  private var isBack = false
  // The permissions asked for on that page.
  private var asked = PermissionsAsked()
  /// Whether the last page started a look since it came, or since Echo came back in front.
  private(set) var lookedHere = false
  /// What the window's own code sheet keeps while it is up, and the time left to answer on it, as ``pairCode``, which
  /// nothing can follow, last said.
  private(set) var code: PairCodeSession?
  private var codeLeft = Duration.zero

  @ObservationIgnored private let echo: EchoController
  @ObservationIgnored private let preferences: Preferences
  @ObservationIgnored private let permissions: PermissionWatch
  @ObservationIgnored private let configuration: Configuration
  @ObservationIgnored private let presence: Presence
  @ObservationIgnored private let clock: AppClock
  @ObservationIgnored private let settings: (SettingsEvent) -> Void
  @ObservationIgnored private let checkUpdates: () -> Void
  /// Whether the window is open, as it says.
  @ObservationIgnored var windowIsOpen = false
  /// The sheet that pairs an iPhone or iPad, made with the window it shows over.
  @ObservationIgnored private(set) var pairCode: PairCodeController?
  @ObservationIgnored private var watch = IntroductionWatch()

  /// Creates the controller, which follows the introduction for the window's life.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - preferences: What the person chose, and where they are in the introduction.
  ///   - permissions: Whether each permission is on.
  ///   - configuration: This copy of Echo and the Mac it runs on, which the introduction's words depend on.
  ///   - presence: Whether the person is at this Mac.
  ///   - clock: The clock its looks wait on.
  ///   - settings: Does what a row of Settings does where a page shows it, as Allow….
  ///   - checkUpdates: Checks for a newer Echo as it ends, as the window opening did not.
  init(
    echo: EchoController,
    preferences: Preferences,
    permissions: PermissionWatch,
    configuration: Configuration,
    presence: Presence,
    clock: AppClock,
    settings: @escaping (SettingsEvent) -> Void,
    checkUpdates: @escaping () -> Void
  ) {
    self.echo = echo
    self.preferences = preferences
    self.permissions = permissions
    self.configuration = configuration
    self.presence = presence
    self.clock = clock
    self.settings = settings
    self.checkUpdates = checkUpdates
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
    watch.followings = [place, look]
  }

  /// What its page draws from; nil while none shows.
  var facts: MacIntroductionFacts? {
    guard let step = preferences.shared.introduction.step else {
      return nil
    }
    return MacIntroductionFacts(
      step: step,
      picked: shares,
      hasChosen: preferences.sharingChosen,
      shares: preferences.shareThisMac,
      sharingWaits: echo.sharingWaits,
      isBack: isBack,
      asked: asked,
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
  func answer(_ event: IntroductionEvent) {
    switch event {
    case .next:
      goOn()
    case .back:
      preferences.shared.introduction.back()
    case .skip:
      preferences.shared.introduction.skip()
      finishIfSetUp()
    case .resume:
      preferences.shared.introduction.resume()
    case .share(let on):
      shares = on
    case .settings(let event):
      set(event)
    case .otherWays, .openSystemSettings:
      // iOS's alone.
      break
    }
  }

  /// Echo opened again on the page it was left on, as Screen Recording asks: the page of permissions says so.
  func cameBack() {
    isBack = preferences.shared.introduction.step == .allow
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

  /// The window closed: the sheet with a code goes with it.
  func windowClosed() {
    windowIsOpen = false
    pairCode?.windowClosed()
  }

  // The main button. What this Mac is for is chosen only here: said once even when it changes nothing, so the page
  // shows it from then on. While an update hands sharing over it would be dropped, so the page waits.
  private func goOn() {
    if let facts, facts.step == .use {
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
      if let permission = Permission(rawValue: id), asked.ask(for: permission, at: clock.now()) {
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

  // The visit open, as it shows, if any.
  private var visit: VisitShown? {
    echo.viewer?.visit.shown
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
    let last = watch.place
    watch.place = place
    finishIfSetUp()
    guard let place, let last, place != last else {
      return
    }
    let turned = place.step != last.step
    let opens = place.isVisiting && !last.isVisiting
    if turned || opens || !place.paired.isSubset(of: last.paired) {
      pairCode?.close()
    }
    asked.follow(on: place.step, guided: place.guide?.permission, allowed: place.allowed)
    if turned {
      shares = nil
      isBack = false
    }
    if last.sharingWaits, !place.sharingWaits {
      echo.startChosenSharing()
    }
    if turned || (place.step != nil && place.isVisiting != last.isVisiting) {
      AccessibilityNotification.ScreenChanged()
        .post()
    }
    if place.isOver, !last.isOver, windowIsOpen, !place.isVisiting {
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
      inFront: windowIsKey && !presence.isAway,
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
    let last = watch.look
    watch.look = look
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
    guard wait != watch.wait else {
      return
    }
    watch.waiting?.cancel()
    watch.waiting = nil
    watch.wait = wait
    guard let wait else {
      return
    }
    // Unstructured: the wait before one look, cancelled as the rule's answer changes, as on leaving the page.
    watch.waiting = Task { [weak self, pause = clock.pause] in
      guard (try? await pause(wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      self.watch.wait = nil
      self.lookedHere = true
      self.echo.startChosenSharing()
      self.echo.lookForMacs(asked: true)
    }
  }
}
