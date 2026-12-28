import EchoModel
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
    (watchOnly.canControl, watchOnly.leave) = (false, .watchOnly)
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

  @Test("Switch Apps is off while Tab is held on the Mac and Spotlight while Space is, the other items still on")
  func commandKeysHeld() {
    let tab = MacItemsPresenter.state(
      name: "Studio",
      symbol: "",
      viewer: live,
      recording: false,
      keysDown: [KeyCode.tab]
    )
    #expect(!tab.switchAppsSends)
    #expect(tab.spotlightSends)
    #expect(tab.sends)
    #expect(tab.reason == nil)
    let space = MacItemsPresenter.state(
      name: "Studio",
      symbol: "",
      viewer: live,
      recording: false,
      keysDown: [KeyCode.space]
    )
    #expect(space.switchAppsSends)
    #expect(!space.spotlightSends)
    #expect(space.sends)
    let both = MacItemsPresenter.state(
      name: "Studio",
      symbol: "",
      viewer: live,
      recording: false,
      keysDown: [KeyCode.tab, KeyCode.space, KeyCode.escape]
    )
    #expect(!both.switchAppsSends)
    #expect(!both.spotlightSends)
    #expect(both.sends)
    let free = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: live, recording: false)
    #expect(free.switchAppsSends)
    #expect(free.spotlightSends)
    var watching = live
    (watching.controlling, watching.sends) = (false, false)
    let watched = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: watching, recording: false)
    #expect(!watched.switchAppsSends)
    #expect(!watched.spotlightSends)
  }

  // One state the menu is checked in, and the reason a person should read then; nil while the items apply.
  struct Case {
    var viewer: ViewerMenuState?
    var recording = false
    var covered = false
    var reaches = true
    var holding = false
    var reason: String?
  }

  @Test("the reason the items say is the one each state calls for, asked alone or with the whole items")
  func reasonInEveryState() {
    var watching = live
    (watching.controlling, watching.sends) = (false, false)
    var paused = live
    paused.sends = false
    var waiting = paused
    (waiting.connected, waiting.controlling) = (false, false)
    var watchOnly = watching
    (watchOnly.canControl, watchOnly.leave) = (false, .watchOnly)
    var needsAccessibility = watching
    (needsAccessibility.canControl, needsAccessibility.leave) = (false, .needsAccessibility)
    // A picture watched by choice, paused: control waits for it, though the Mac allows it.
    var watchedPaused = watching
    watchedPaused.canControl = false
    let cases = [
      Case(viewer: live),
      Case(viewer: live, recording: true, reason: MacMenuWords.recording),
      Case(viewer: live, recording: true, covered: true, holding: true, reason: MacMenuWords.recording),
      Case(viewer: live, covered: true, reason: MacMenuWords.covered),
      Case(viewer: live, reaches: false, reason: MacMenuWords.covered),
      Case(viewer: live, holding: true, reason: MacMenuWords.holding),
      Case(viewer: live, covered: true, holding: true, reason: MacMenuWords.covered),
      Case(viewer: watching, reason: MacMenuWords.watching),
      Case(viewer: watching, reaches: false, reason: MacMenuWords.watching),
      Case(viewer: watching, holding: true, reason: MacMenuWords.watching),
      Case(viewer: watching, covered: true, reason: MacMenuWords.covered),
      Case(viewer: paused, reason: MacMenuWords.paused),
      Case(viewer: paused, reaches: false, holding: true, reason: MacMenuWords.paused),
      Case(viewer: waiting, reason: MacMenuWords.paused),
      Case(viewer: watchOnly, reason: MacMenuWords.watchOnly),
      Case(viewer: watchOnly, recording: true, reason: MacMenuWords.recording),
      Case(viewer: needsAccessibility, reason: MacMenuWords.needsAccessibility),
      Case(viewer: watchedPaused, reason: MacMenuWords.paused),
      Case(viewer: nil, reason: MacMenuWords.watching),
      Case(viewer: nil, reaches: false, holding: true, reason: MacMenuWords.watching),
      Case(viewer: nil, covered: true, reason: MacMenuWords.covered),
      Case(viewer: nil, recording: true, reason: MacMenuWords.recording),
    ]
    for state in cases {
      let alone = MacItemsPresenter.availability(
        viewer: state.viewer,
        recording: state.recording,
        covered: state.covered,
        reaches: state.reaches,
        holding: state.holding
      )
      let items = MacItemsPresenter.state(
        name: "Studio",
        symbol: "",
        viewer: state.viewer,
        recording: state.recording,
        covered: state.covered,
        reaches: state.reaches,
        holding: state.holding
      )
      #expect(alone.reason == state.reason)
      #expect(alone.sends == (state.reason == nil))
      #expect(items.reason == state.reason)
      #expect(items.sends == (state.reason == nil))
    }
  }

  @Test("the menu offers what this device keeps or may keep: Find, ⌘B, Close, Minimize, Hide, Quit and ⇧⌘5")
  func commands() {
    let written = MacItemsPresenter.commands.map(MacCommandKeys.written)
    #expect(written == ["⌘F", "⌘B", "⌘W", "⌘M", "⌘H", "⌘Q", "⇧⌘5"])
  }
}
