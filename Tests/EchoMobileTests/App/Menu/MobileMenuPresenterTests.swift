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

  @Test("the Mac's menu shows while a visit is under way, with its icon, its displays and the way out")
  func macMenuWhileVisiting() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    let state = MobileMenuPresenter.state(viewer: viewer, visit: shown)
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
    let state = MobileMenuPresenter.state(viewer: controlling, visit: nil)
    #expect(state.settingsOn)
    #expect(state.statsOn)
    #expect(state.scaleOn)
    #expect(!state.showsKeys)
    #expect(state.toggles)
    #expect(state.shortcut == .standard)
    #expect(controlling.controlTitle == MenuBarWords.giveBack)
    let watching = MobileMenuPresenter.state(viewer: viewer, visit: nil)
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
    let shown = MobileMenuPresenter.state(viewer: controlling, visit: visit(.connected(watching)))
    #expect(shown.keysOn)
    #expect(shown.keysTitle == MobileMenuWords.showKeys)
    let asked = MobileKeysChoice(showKeys: .always)
    let hiding = MobileMenuPresenter.state(viewer: controlling, visit: visit(.connected(watching)), keys: asked)
    #expect(hiding.keysTitle == MobileMenuWords.hideKeys)
    #expect(!MobileMenuPresenter.state(viewer: viewer, visit: nil).keysOn)
  }

  @Test("the menu says Hide Keys while the person's choice shows the row, Automatically where it helps too")
  func keysTitleFollowsTheRow() {
    let helping = MobileMenuPresenter.state(viewer: viewer, visit: nil, keys: MobileKeysChoice(rowHelps: true))
    #expect(helping.keysTitle == MobileMenuWords.hideKeys)
    let off = MobileKeysChoice(showKeys: .never, rowHelps: true)
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: nil, keys: off).keysTitle == MobileMenuWords.showKeys)
  }

  @Test("while a shortcut is recorded, nothing of Echo's takes its keys, Take Control too")
  func quietWhileRecording() {
    var controllable = viewer
    controllable.canControl = true
    let state = MobileMenuPresenter.state(viewer: controllable, visit: nil, keys: MobileKeysChoice(recording: true))
    #expect(!state.settingsOn)
    #expect(!state.statsOn)
    #expect(!state.showsKeys)
    #expect(!state.toggles)
  }

  @Test("the Mac's menu sends ⌘Tab and ⌘Space only while controlling, by ⌥Tab and ⌥Space while those are remapped")
  func macMenuSends() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    var controlling = viewer
    controlling.canControl = true
    controlling.controlling = true
    let mac = try #require(MobileMenuPresenter.state(viewer: controlling, visit: visit(.connected(watching))).mac)
    #expect(mac.items.switchApps == "Switch Apps on Studio")
    #expect(mac.items.spotlight == "Spotlight on Studio")
    #expect(mac.items.quitApp == "Quit App on Studio")
    #expect(mac.items.sends)
    #expect(mac.remapped)
    let plain = MobileKeysChoice(keyboard: KeyboardChoice(remaps: false))
    let unmapped = try #require(
      MobileMenuPresenter.state(viewer: controlling, visit: visit(.connected(watching)), keys: plain).mac
    )
    #expect(!unmapped.remapped)
    let watched = try #require(MobileMenuPresenter.state(viewer: viewer, visit: visit(.connected(watching))).mac)
    #expect(!watched.items.sends)
  }

  @Test("View gains Show Keyboard as it is given while a visit is under way, and not once it ended")
  func keyboardItem() {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    #expect(
      MobileMenuPresenter.state(viewer: viewer, visit: shown, keyboard: "Show Keyboard").keyboardTitle
        == "Show Keyboard"
    )
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: shown).keyboardTitle == nil)
    let ended = visit(.ended(.stopped), ended: true)
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: ended, keyboard: "Show Keyboard").keyboardTitle == nil)
  }

  @Test("no Mac's menu shows while no visit is open, or once it ended")
  func noMacMenuOtherwise() {
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: nil).mac == nil)
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: visit(.ended(.stopped), ended: true)).mac == nil)
  }
}
