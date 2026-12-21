import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct ControlNoteRuleTests {
  @Test("the note shows as control first begins in a visit, and not again in a window, where the ring says it")
  func onceInAWindow() {
    var rule = ControlNoteRule()
    let modes: [ViewerMode] = [.watching, .controlling, .controlling, .watching, .controlling]
    let shown = modes.map { rule.drawn(chrome($0), hasScreen: false) }
    #expect(shown == [false, true, false, false, false])
    rule.newVisit()
    let again = rule.drawn(chrome(.controlling), hasScreen: false)
    #expect(again)
  }

  @Test("while the picture has the screen the note shows each time control begins")
  func eachTimeOnTheScreen() {
    var rule = ControlNoteRule()
    let modes: [ViewerMode] = [.controlling, .watching, .controlling]
    let shown = modes.map { rule.drawn(chrome($0), hasScreen: true) }
    #expect(shown == [true, false, true])
  }

  @Test("the note may show only while control is under way on a live picture")
  func onlyWhileControlling() {
    #expect(ControlNoteRule.shows(chrome(.controlling)))
    #expect(!ControlNoteRule.shows(chrome(.watching)))
    var paused = chrome(.controlling)
    paused.hasPicture = false
    #expect(!ControlNoteRule.shows(paused))
  }

  // A visit's chrome in `mode`, its picture drawn.
  private func chrome(_ mode: ViewerMode) -> ViewerChromeState {
    var watching = Watching(name: "Studio")
    watching.display = DisplayInfo.retina(id: 1, name: "", width: 1728, height: 1117)
    watching.pictureShown = true
    return ChromeFacts.window(
      .connected(watching),
      macs: VisitMacs(own: "Studio", id: "studio", thisDevice: "MacBook Pro", looks: MacLooks(), here: .mac),
      mode: mode
    )
  }
}
