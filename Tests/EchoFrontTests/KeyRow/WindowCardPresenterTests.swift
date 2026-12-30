import EchoModel
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct WindowCardPresenterTests {
  private func card(_ named: NamedThings) -> WindowCardState {
    let chrome = ChromeFacts.chrome(.connected(.sample()), here: .iPad, named: "Studio")
    return WindowCardPresenter.state(named, chrome: chrome, look: .pictures, zooms: true)
  }

  private func named(_ windows: [MacWindow]) -> NamedThings {
    var named = NamedThings()
    named.want(.windows)
    _ = named.due(controlled: true)
    _ = named.heard(.things(MacThings(ask: 1, firstOf: windows, apps: [])))
    return named
  }

  @Test("the first window the Mac names is the one in front, and no other")
  func front() {
    let card = card(named([.sample(id: 7, app: "Numbers", title: "Budget"), .sample(id: 9, app: "Mail", title: "In")]))
    #expect(card.windows.map(\.id) == [7, 9])
    #expect(card.windows.map(\.isFront) == [true, false])
    #expect(card.empty == nil)
  }

  @Test("that no windows are open is said only once the Mac answered so, and that it said nothing only late")
  func empty() {
    var waiting = NamedThings()
    waiting.want(.windows)
    #expect(card(waiting).empty?.isLate == true)
    _ = waiting.due(controlled: true)
    #expect(card(waiting).empty?.isLate == true)
    #expect(card(named([])).empty?.words == "Studio has no windows open.")
  }
}
