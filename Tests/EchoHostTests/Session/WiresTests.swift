import EchoWire
import Testing

@testable import EchoHost

struct WiresTests {
  @Test("a picture that may run again before the viewer showed anything starts nothing, and after, what it last showed")
  func showAgain() async {
    let unshown = HostSession.Wires(gate: InputGate(true))
    var nothing = unshown.viewports.makeAsyncIterator()
    unshown.showAgain()
    unshown.finish()
    #expect(await nothing.next() == nil)

    let wires = HostSession.Wires(gate: InputGate(true))
    var viewports = wires.viewports.makeAsyncIterator()
    let first = Viewport(display: 1, width: 1600, height: 1000)
    let last = Viewport(display: 1, width: 1200, height: 800)
    wires.show(first)
    #expect(await viewports.next() == first)
    wires.show(last)
    #expect(await viewports.next() == last)
    wires.showAgain()
    #expect(await viewports.next() == last)
  }

  @Test("a viewport is still wanted while it is the one shown last, asked again or not, and no longer once one newer is")
  func wants() {
    let wires = HostSession.Wires(gate: InputGate(true))
    let first = Viewport(display: 1, width: 1600, height: 1000)
    var askedAgain = first
    askedAgain.ask = 3
    wires.show(first)
    #expect(wires.wants(first))
    #expect(wires.wants(askedAgain))
    wires.show(Viewport(display: 2, width: 1600, height: 1000))
    #expect(!wires.wants(first))
  }
}
