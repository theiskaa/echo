import EchoUI
import EchoViewer
import Testing

@testable import EchoFront
@testable import EchoMobile

@MainActor
struct MobileMenuPresenterTests {
  private let viewer = ViewerMenuState(
    connected: true,
    canControl: false,
    controlling: false,
    showsStats: true,
    scale: .actual
  )

  // A visit to Studio in `phase`, its Mac with two displays, the second shown.
  private func visit(_ phase: VisitPhase, ended: Bool = false) -> VisitShown {
    var chrome = ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Studio", id: "studio", thisDevice: MobileWords.iPad, looks: MacLooks(), here: .iPad),
        phase: phase,
        mode: .watching,
        scale: .actual,
        showsStats: true,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: "",
        keysCapped: ""
      )
    )
    chrome.displays = ["Built-in Retina Display", "Studio Display"]
    chrome.shownDisplay = 1
    return VisitShown(
      address: "studio",
      choiceID: "studio",
      serial: 1,
      chrome: chrome,
      letIn: !ended,
      ended: ended,
      onStage: !ended,
      pulse: 0,
      icon: .macStudio
    )
  }

  // The menu bar with the zoom at Fit or 100%.
  private func menu(
    viewer: ViewerMenuState?,
    visit: VisitShown?,
    keys: MobileKeysChoice = MobileKeysChoice(),
    keyboard: String? = nil,
    pointing: TouchMode? = nil,
    covered: Bool = false,
    keysDown: Set<UInt16> = []
  ) -> MobileMenuState {
    MobileMenuPresenter.state(
      viewer: viewer,
      visit: visit,
      keys: keys,
      keyboard: keyboard,
      between: false,
      pointing: pointing,
      covered: covered,
      keysDown: keysDown
    )
  }

  @Test("the Mac's menu shows while a visit is under way, with its icon, its displays and the way out")
  func macMenuWhileVisiting() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    let state = menu(viewer: viewer, visit: shown)
    #expect(state.viewer == viewer)
    let mac = try #require(state.mac)
    #expect(mac.items.name == "Studio")
    #expect(mac.items.symbol == MacIcon.macStudio.symbol)
    #expect(mac.displays == ["Built-in Retina Display", "Studio Display"])
    #expect(mac.shownDisplay == 1)
    #expect(mac.leave == shown.chrome.trailing)
  }

  @Test("while controlling, Echo's own items stay a click away but drop their keys, and Take Control gives it back")
  func quietWhileControlling() {
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    let state = menu(viewer: controlling, visit: nil)
    #expect(state.settingsOn)
    #expect(state.statsOn)
    #expect(state.scaleOn)
    #expect(!state.showsKeys)
    #expect(state.toggles)
    #expect(state.shortcut == .standard)
    #expect(controlling.controlTitle == MenuBarWords.giveBack)
    let watching = menu(viewer: viewer, visit: nil)
    #expect(watching.settingsOn)
    #expect(watching.statsOn)
    #expect(watching.scaleOn)
    #expect(watching.showsKeys)
    #expect(!watching.toggles)
    #expect(viewer.controlTitle == MenuBarWords.takeControl)
    #expect(viewer.statsTitle == MenuBarWords.hideStats)
  }

  @Test("Show Keys applies while a visit is under way, controlling too, and says Hide Keys once asked for")
  func showKeys() {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    let shown = menu(viewer: controlling, visit: visit(.connected(watching)))
    #expect(shown.keysOn)
    #expect(shown.keysTitle == MobileMenuWords.showKeys)
    let asked = MobileKeysChoice(showKeys: .always)
    let hiding = menu(viewer: controlling, visit: visit(.connected(watching)), keys: asked)
    #expect(hiding.keysTitle == MobileMenuWords.hideKeys)
    #expect(!menu(viewer: viewer, visit: nil).keysOn)
  }

  @Test("the menu says Hide Keys while the person's choice shows the row, Automatically where it helps too")
  func keysTitleFollowsTheRow() {
    let helping = menu(viewer: viewer, visit: nil, keys: MobileKeysChoice(rowHelps: true))
    #expect(helping.keysTitle == MobileMenuWords.hideKeys)
    let off = MobileKeysChoice(showKeys: .never, rowHelps: true)
    #expect(menu(viewer: viewer, visit: nil, keys: off).keysTitle == MobileMenuWords.showKeys)
  }

  @Test("while a shortcut is recorded, nothing of Echo's takes its keys, Take Control too")
  func quietWhileRecording() {
    var controllable = viewer
    controllable.canControl = true
    let state = menu(viewer: controllable, visit: nil, keys: MobileKeysChoice(recording: true))
    #expect(!state.settingsOn)
    #expect(!state.statsOn)
    #expect(!state.showsKeys)
    #expect(!state.toggles)
  }

  @Test("the Mac's menu sends its keys only while they reach it, by ⌥Tab and ⌥Space while those are remapped")
  func macMenuSends() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    controlling.sends = true
    let mac = try #require(menu(viewer: controlling, visit: visit(.connected(watching))).mac)
    #expect(mac.items.switchApps == "Switch Apps")
    #expect(mac.items.spotlight == "Spotlight")
    #expect(mac.items.commands.map(\.command) == MacItemsPresenter.commands)
    #expect(mac.items.sends)
    #expect(mac.items.reason == nil)
    #expect(mac.remapped)
    let plain = MobileKeysChoice(keyboard: KeyboardChoice(remaps: false))
    let unmapped = try #require(
      menu(viewer: controlling, visit: visit(.connected(watching)), keys: plain).mac
    )
    #expect(!unmapped.remapped)
    let watched = try #require(menu(viewer: viewer, visit: visit(.connected(watching))).mac)
    #expect(!watched.items.sends)
    let recording = MobileKeysChoice(recording: true)
    let recorded = try #require(menu(viewer: controlling, visit: visit(.connected(watching)), keys: recording).mac)
    #expect(!recorded.items.sends)
  }

  @Test("while Tab is held on the Mac Switch Apps is greyed out, and Spotlight while Space is, the rest still on")
  func macMenuKeysHeld() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    controlling.sends = true
    let shown = visit(.connected(watching))
    let tab = try #require(menu(viewer: controlling, visit: shown, keysDown: [KeyCode.tab]).mac)
    #expect(!tab.items.switchAppsSends)
    #expect(tab.items.spotlightSends)
    #expect(tab.items.sends)
    let space = try #require(menu(viewer: controlling, visit: shown, keysDown: [KeyCode.space]).mac)
    #expect(space.items.switchAppsSends)
    #expect(!space.items.spotlightSends)
    #expect(space.items.sends)
  }

  @Test("while a paused picture holds control, the Mac's menu is greyed out and says it waits for the picture")
  func macMenuWaitsWhilePaused() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var paused = viewer
    paused.canControl = true
    paused.controlling = true
    let mac = try #require(menu(viewer: paused, visit: visit(.connected(watching))).mac)
    #expect(!mac.items.sends)
    #expect(mac.items.reason == MacMenuWords.paused)
  }

  @Test("while Settings or the list of Macs covers the picture, the Mac's menu is greyed out and says to go back")
  func macMenuGreyWhileCovered() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    controlling.sends = true
    let mac = try #require(menu(viewer: controlling, visit: visit(.connected(watching)), covered: true).mac)
    #expect(!mac.items.sends)
    #expect(mac.items.reason == MacMenuWords.covered)
    #expect(mac.leave == visit(.connected(watching)).chrome.trailing)
  }

  @Test("View gains Show Keyboard as it is given while a visit is under way, and not once it ended")
  func keyboardItem() {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    #expect(
      menu(viewer: viewer, visit: shown, keyboard: "Show Keyboard").keyboardTitle
        == "Show Keyboard"
    )
    #expect(menu(viewer: viewer, visit: shown).keyboardTitle == nil)
    let ended = visit(.ended(.stopped), ended: true)
    #expect(menu(viewer: viewer, visit: ended, keyboard: "Show Keyboard").keyboardTitle == nil)
  }

  @Test("while the person controls a Mac, View offers the other way to point, and nothing while they only watch")
  func otherWayToPoint() {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    #expect(
      menu(viewer: controlling, visit: shown, pointing: .touch).pointing
        == PointingItemState(title: MobileMenuWords.useTrackpad, symbol: KeyRowSymbols.trackpadMode)
    )
    #expect(
      menu(viewer: controlling, visit: shown, pointing: .trackpad).pointing
        == PointingItemState(title: MobileMenuWords.useTouch, symbol: KeyRowSymbols.touchMode)
    )
    #expect(menu(viewer: viewer, visit: shown, pointing: .touch).pointing == nil)
    #expect(menu(viewer: controlling, visit: visit(.ended(.stopped), ended: true), pointing: .touch).pointing == nil)
  }

  @Test("a zoom that is neither Fit nor 100% is told to the menu, which then checks neither")
  func betweenFitAndActual() {
    let state = MobileMenuPresenter.state(
      viewer: viewer,
      visit: nil,
      keys: MobileKeysChoice(),
      keyboard: nil,
      between: true,
      pointing: nil
    )
    #expect(state.between)
    #expect(!menu(viewer: viewer, visit: nil).between)
  }

  @Test("no Mac's menu shows while no visit is open, or once it ended")
  func noMacMenuOtherwise() {
    #expect(menu(viewer: viewer, visit: nil).mac == nil)
    #expect(menu(viewer: viewer, visit: visit(.ended(.stopped), ended: true)).mac == nil)
  }
}
