import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct InputRouteTests {
  private let focused = WindowFocus(isKey: true, isOnActiveSpace: true, isAway: false)
  private let unfocused = WindowFocus(isKey: false, isOnActiveSpace: true, isAway: false)

  private let display = DisplayInfo.retina(id: 1, name: "D", width: 50, height: 25)

  private func chrome(_ phase: VisitPhase, mode: ViewerMode) -> ViewerChromeState {
    ChromeFacts.window(
      phase,
      macs: VisitMacs(own: "a", id: "", thisDevice: "b", looks: MacLooks(), here: .mac),
      mode: mode
    )
  }

  @Test("input goes to the other Mac only while controlling, with the window key and a live picture")
  func route() {
    var watching = shown()
    #expect(InputRoute.isControlling(focused, chrome(.connected(watching), mode: .controlling), covered: false))
    #expect(!InputRoute.isControlling(unfocused, chrome(.connected(watching), mode: .controlling), covered: false))
    #expect(!InputRoute.isControlling(focused, chrome(.connected(watching), mode: .watching), covered: false))
    #expect(!InputRoute.isControlling(focused, chrome(.reconnecting(watching), mode: .controlling), covered: false))
    watching.locked = true
    #expect(!InputRoute.isControlling(focused, chrome(.connected(watching), mode: .controlling), covered: false))
  }

  private func shown(_ notice: Notice? = nil) -> Watching {
    var watching = Watching(name: "a")
    watching.display = display
    watching.pictureShown = true
    if let notice {
      watching.note(notice)
    }
    return watching
  }

  @Test("while watching a Mac that can be controlled, with the window in front, the control shortcut alone is caught")
  func caughtWhileWatching() {
    let watching = chrome(.connected(shown()), mode: .watching)
    #expect(InputRoute.caught(focused, watching, systemShortcuts: true, covered: false) == .toggle)
  }

  @Test("a watch-only Mac, a window behind or no picture catches nothing")
  func caughtNothing() {
    let watchOnly = chrome(.connected(shown(.watchOnly)), mode: .watching)
    #expect(InputRoute.caught(focused, watchOnly, systemShortcuts: true, covered: false) == .nothing)
    let watching = chrome(.connected(shown()), mode: .watching)
    #expect(InputRoute.caught(unfocused, watching, systemShortcuts: true, covered: false) == .nothing)
    #expect(
      InputRoute.caught(focused, chrome(.connecting, mode: .watching), systemShortcuts: true, covered: false)
        == .nothing
    )
  }

  @Test("controlling catches every key only when system shortcuts go to the other Mac")
  func caughtWhileControlling() {
    let controlling = chrome(.connected(shown()), mode: .controlling)
    #expect(InputRoute.caught(focused, controlling, systemShortcuts: true, covered: false) == .everything)
    #expect(InputRoute.caught(focused, controlling, systemShortcuts: false, covered: false) == .toggle)
  }

  @Test(
    "while a paused picture would bring control back, the control shortcut alone is caught, so it can be given back"
  )
  func caughtWhilePaused() {
    let returning = chrome(.reconnecting(shown()), mode: .controlling)
    #expect(InputRoute.caught(focused, returning, systemShortcuts: true, covered: false) == .toggle)
    #expect(!InputRoute.isControlling(focused, returning, covered: false))
    let watching = chrome(.reconnecting(shown()), mode: .watching)
    #expect(InputRoute.caught(focused, watching, systemShortcuts: true, covered: false) == .nothing)
  }

  @Test(
    "nothing goes to the other Mac while the sidebar or the prompt covers it, and the control shortcut is caught"
  )
  func covered() {
    var watching = Watching(name: "a")
    watching.display = display
    watching.pictureShown = true
    let controlling = chrome(.connected(watching), mode: .controlling)
    #expect(!InputRoute.isControlling(focused, controlling, covered: true))
    #expect(InputRoute.caught(focused, controlling, systemShortcuts: true, covered: true) == .toggle)
  }

  @Test("the keys are the other Mac's while Control is chosen and nothing is over its picture, paused or not")
  func theirs() {
    var locked = shown()
    locked.locked = true
    for phase in [VisitPhase.connected(shown()), .reconnecting(shown())] {
      #expect(InputRoute.keysAreTheirs(chrome(phase, mode: .controlling), covered: false))
      #expect(!InputRoute.keysAreTheirs(chrome(phase, mode: .controlling), covered: true))
      #expect(!InputRoute.keysAreTheirs(chrome(phase, mode: .watching), covered: false))
    }
    for phase in [VisitPhase.connecting, .connected(locked), .reconnecting(locked), .ended(.stopped)] {
      #expect(!InputRoute.keysAreTheirs(chrome(phase, mode: .controlling), covered: false))
    }
    #expect(!InputRoute.keysAreTheirs(nil, covered: false))
  }

  @Test("control stops for good as the person chooses Watch, paused or not, or the device locks, but not for a pause")
  func stopsForGood() {
    let away = WindowFocus(isKey: true, isOnActiveSpace: true, isAway: true)
    let controlling = chrome(.connected(shown()), mode: .controlling)
    let paused = chrome(.reconnecting(shown()), mode: .controlling)
    #expect(!InputRoute.stopsForGood(focused, controlling))
    #expect(!InputRoute.stopsForGood(unfocused, controlling))
    #expect(!InputRoute.stopsForGood(focused, paused))
    #expect(InputRoute.stopsForGood(focused, chrome(.connected(shown()), mode: .watching)))
    #expect(InputRoute.stopsForGood(focused, chrome(.reconnecting(shown()), mode: .watching)))
    #expect(InputRoute.stopsForGood(away, controlling))
    #expect(InputRoute.stopsForGood(away, paused))
    #expect(InputRoute.stopsForGood(focused, nil))
  }

  @Test("nothing goes to the other Mac and no key is caught without a visit, however the window stands")
  func noVisit() {
    #expect(!InputRoute.isControlling(focused, nil, covered: false))
    #expect(InputRoute.caught(focused, nil, systemShortcuts: true, covered: false) == .nothing)
  }

  @Test("nothing goes from a Space the person isn't on, though the window is still key")
  func otherSpace() {
    let elsewhere = WindowFocus(isKey: true, isOnActiveSpace: false, isAway: false)
    let controlling = chrome(.connected(shown()), mode: .controlling)
    #expect(!InputRoute.isControlling(elsewhere, controlling, covered: false))
    #expect(InputRoute.caught(elsewhere, controlling, systemShortcuts: true, covered: false) == .nothing)
  }

  @Test("key before its Space is on screen: nothing yet")
  func keyBeforeSpace() {
    let early = WindowFocus(isKey: true, isOnActiveSpace: false, isAway: false)
    #expect(!InputRoute.isControlling(early, chrome(.connected(shown()), mode: .controlling), covered: false))
    #expect(InputRoute.isControlling(focused, chrome(.connected(shown()), mode: .controlling), covered: false))
  }

  @Test("where windows have no Spaces, losing key lets go though the Space never changes, and coming back takes over")
  func keyWithoutSpaces() {
    let controlling = chrome(.connected(shown()), mode: .controlling)
    #expect(InputRoute.isControlling(WindowFocus(isKey: true), controlling, covered: false))
    #expect(!InputRoute.isControlling(WindowFocus(isKey: false), controlling, covered: false))
    #expect(
      InputRoute.caught(WindowFocus(isKey: false), controlling, systemShortcuts: false, covered: false) == .nothing
    )
    #expect(InputRoute.isControlling(WindowFocus(isKey: true), controlling, covered: false))
  }
}
