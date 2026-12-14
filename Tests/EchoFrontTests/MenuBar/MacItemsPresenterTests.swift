import EchoUI
import Testing

@testable import EchoFront

struct MacItemsPresenterTests {
  private let live = ViewerMenuState(
    connected: true,
    canControl: true,
    controlling: true,
    showsStats: false,
    scale: .fit,
    scales: true,
    sends: true
  )

  @Test("the Mac's items apply only while they reach it, and say why not otherwise")
  func reasons() {
    var watching = live
    watching.controlling = false
    watching.sends = false
    var paused = live
    paused.sends = false
    var watchOnly = watching
    watchOnly.canControl = false
    #expect(MacItemsPresenter.reason(live, recording: false) == nil)
    #expect(MacItemsPresenter.reason(watching, recording: false) == MacMenuWords.watching)
    #expect(MacItemsPresenter.reason(paused, recording: false) == MacMenuWords.paused)
    #expect(MacItemsPresenter.reason(watchOnly, recording: false) == MacMenuWords.watchOnly)
    #expect(MacItemsPresenter.reason(live, recording: true) == MacMenuWords.recording)
    let items = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: paused, recording: false)
    #expect(!items.sends)
    #expect(items.reason == MacMenuWords.paused)
  }

  @Test(
    "the Mac's items don't apply while something covers the picture, nor while a key sent there is still held or input goes elsewhere"
  )
  func coveredOrHolding() {
    let covered = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: live, recording: false, covered: true)
    #expect(!covered.sends)
    #expect(covered.reason == MacMenuWords.covered)
    let holding = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: live, recording: false, holding: true)
    #expect(!holding.sends)
    #expect(holding.reason == MacMenuWords.holding)
    let away = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: live, recording: false, reaches: false)
    #expect(!away.sends)
    #expect(away.reason == MacMenuWords.covered)
    var watching = live
    watching.sends = false
    watching.controlling = false
    let watched = MacItemsPresenter.state(
      name: "Studio",
      symbol: "",
      viewer: watching,
      recording: false,
      reaches: false
    )
    #expect(watched.reason == MacMenuWords.watching)
    #expect(MacItemsPresenter.reason(watching, recording: false, covered: true) == MacMenuWords.covered)
    #expect(MacItemsPresenter.reason(watching, recording: false, holding: true) == MacMenuWords.watching)
  }

  @Test("the menu offers what this device keeps or may keep: Find, ⌘B, Close, Minimize, Hide, Quit and ⇧⌘5")
  func commands() {
    let written = MacItemsPresenter.commands.map(MacCommandKeys.written)
    #expect(written == ["⌘F", "⌘B", "⌘W", "⌘M", "⌘H", "⌘Q", "⇧⌘5"])
  }
}
