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

  @Test("whether the items apply, asked alone, is what the whole items say, in every state a visit can be in")
  func availabilityAsTheItems() {
    var watching = live
    (watching.controlling, watching.sends) = (false, false)
    var paused = live
    paused.sends = false
    var waiting = paused
    (waiting.connected, waiting.controlling) = (false, false)
    var watchOnly = watching
    watchOnly.canControl = false
    let flags = [false, true]
    for viewer in [nil, live, watching, paused, waiting, watchOnly] {
      for recording in flags {
        for covered in flags {
          for reaches in flags {
            for holding in flags {
              let items = MacItemsPresenter.state(
                name: "Studio",
                symbol: "",
                viewer: viewer,
                recording: recording,
                covered: covered,
                reaches: reaches,
                holding: holding
              )
              let alone = MacItemsPresenter.availability(
                viewer: viewer,
                recording: recording,
                covered: covered,
                reaches: reaches,
                holding: holding
              )
              #expect(alone.reason == items.reason)
              #expect(alone.sends == items.sends)
            }
          }
        }
      }
    }
  }

  @Test("the menu offers what this device keeps or may keep: Find, ⌘B, Close, Minimize, Hide, Quit and ⇧⌘5")
  func commands() {
    let written = MacItemsPresenter.commands.map(MacCommandKeys.written)
    #expect(written == ["⌘F", "⌘B", "⌘W", "⌘M", "⌘H", "⌘Q", "⇧⌘5"])
  }
}
