import EchoModel
import EchoViewer
import Testing

@testable import EchoFront

extension VisitStateTests {
  @Test("a front end's zoom between the stops shows neither scale chosen, and the menu ticks neither")
  func zoomBetween() {
    var state = VisitState()
    let picture = Watching.sample()
    state.phase = .connected(picture)
    let between = ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true)
    state.zoomed(between)
    var facts = ChromeFacts.sample(.connected(picture))
    facts.scale = state.scale
    facts.between = state.zoom.between
    let chrome = ViewerPresenter.chrome(facts)
    #expect(chrome.shownScale == nil)
    let menu = state.menu(chrome)
    #expect(menu.scale == .actual)
    #expect(menu.zoom == between)
  }

  @Test("choosing Fit or 100% stands at that stop until the front end says where its zoom went")
  func chosenStop() {
    var state = VisitState()
    state.zoomed(ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true))
    state.show(scale: .fit)
    #expect(state.zoom == ZoomStanding.fit)
    state.show(scale: .actual)
    #expect(state.zoom == ZoomStanding(scale: .actual, between: false, zoomsIn: true, zoomsOut: true))
  }
}
