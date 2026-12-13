import EchoTestSupport
import EchoViewer
import Testing

@testable import EchoFront

@MainActor
struct PictureGateTests {
  @Test("a session's pictures are dropped once its session ended, or once its visit's gate shut")
  func shutGatesDrop() {
    let visit = PictureGate()
    let ended = PictureGate(within: visit)
    let next = PictureGate(within: visit)
    ended.shut()
    var drawn: [String] = []
    #expect(!ended.passes(1) { drawn.append("ended") })
    #expect(next.passes(1) { drawn.append("next") })
    visit.shut()
    #expect(!next.passes(1) { drawn.append("after the visit") })
    #expect(drawn == ["next"])
  }

  @Test("a session's gate is open only while it and its visit's gate are, so nothing it sent lands after either shut")
  func openWithItsVisit() {
    let visit = PictureGate()
    let ended = PictureGate(within: visit)
    let next = PictureGate(within: visit)
    let ran = Recorder<String>()
    ended.shut()
    ended.whileOpen { ran.record("ended") }
    next.whileOpen { ran.record("next") }
    visit.shut()
    next.whileOpen { ran.record("next after its visit") }
    #expect(ran.all == ["next"])
  }

  @Test("a gate that lets every generation through passes every frame, as a Mac's does")
  func everyGeneration() {
    let gate = PictureGate(within: PictureGate())
    gate.letThrough(2)
    #expect(gate.passes(1) {})
    #expect(gate.passes(3) {})
  }

  @Test("a gate by generation passes only the generation let through, none before it is let through")
  func oneGeneration() {
    let gate = PictureGate(within: PictureGate(), byGeneration: true)
    var drawn: [UInt32] = []
    #expect(!gate.passes(1) { drawn.append(1) })
    gate.letThrough(1)
    #expect(gate.passes(1) { drawn.append(1) })
    #expect(!gate.passes(2) { drawn.append(2) })
    gate.letThrough(2)
    #expect(!gate.passes(1) { drawn.append(1) })
    #expect(gate.passes(2) { drawn.append(2) })
    #expect(drawn == [1, 2])
  }

  @Test("a gate held lets no generation through, the one let through before included, until the next is let through")
  func heldGate() {
    let gate = PictureGate(within: PictureGate(), byGeneration: true)
    gate.letThrough(1)
    gate.hold()
    #expect(!gate.passes(1) {})
    gate.letThrough(2)
    #expect(gate.passes(2) {})
  }

  @Test("a generation let through at a size passes only pictures drawn into a drawable of that size")
  func sizedGeneration() {
    let gate = PictureGate(within: PictureGate(), byGeneration: true)
    gate.letThrough(3, size: PictureSize(width: 1040, height: 780))
    #expect(!gate.passes(3, drawable: PictureSize(width: 1200, height: 776)) {})
    #expect(gate.passes(3, drawable: PictureSize(width: 1040, height: 780)) {})
    #expect(!gate.passes(2, drawable: PictureSize(width: 1040, height: 780)) {})
  }
}
