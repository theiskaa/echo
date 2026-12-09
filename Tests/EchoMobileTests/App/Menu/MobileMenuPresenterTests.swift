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
  private func visit(_ phase: ViewerPhase, ended: Bool = false) -> VisitShown {
    var chrome = ViewerPresenter.chrome(
      macs: VisitMacs(own: "Studio", id: "studio", thisMac: MobileWords.iPad, looks: MacLooks(), here: .iPad),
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
      pulse: 0
    )
  }

  @Test("the Mac's menu shows while a visit is under way, with its displays and the way out")
  func macMenuWhileVisiting() throws {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    let shown = visit(.connected(watching))
    let state = MobileMenuPresenter.state(viewer: viewer, visit: shown)
    #expect(state.viewer == viewer)
    let mac = try #require(state.mac)
    #expect(mac.name == "Studio")
    #expect(mac.displays == ["Built-in Retina Display", "Studio Display"])
    #expect(mac.shownDisplay == 1)
    #expect(mac.leave == shown.chrome.trailing)
  }

  @Test("no Mac's menu shows while no visit is open, or once it ended")
  func noMacMenuOtherwise() {
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: nil).mac == nil)
    #expect(MobileMenuPresenter.state(viewer: viewer, visit: visit(.ended(.stopped), ended: true)).mac == nil)
  }
}
