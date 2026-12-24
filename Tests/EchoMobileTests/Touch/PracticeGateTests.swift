import EchoWire
import Testing

@testable import EchoMobile

struct PracticeGateTests {
  @Test("while practising, a let go goes, and no move of the pointer, click, drag or scroll does")
  func onlyLetGoGoes() throws {
    var gate = PracticeGate()
    let sent = [try move(), try click(down: true), try move(held: .left), try click(down: false), scroll(.began)]
    let all = sent + [.letGo(LetGo())]
    let gone = all.map { gate.passes($0, practising: true) }
    #expect(gone == [false, false, false, false, false, true])
  }

  @Test("the pointer is to be told once where practice moved it, and not where nothing moved it")
  func pointerToTell() throws {
    var gate = PracticeGate()
    let untouched = gate.pointerToTell()
    _ = gate.passes(try move(), practising: true)
    let moved = gate.pointerToTell()
    let again = gate.pointerToTell()
    _ = gate.passes(try move(), practising: false)
    let real = gate.pointerToTell()
    #expect([untouched, moved, again, real] == [false, true, false, false])
  }

  @Test("a press practised stays held back to its up after the lesson ends, and the next press goes")
  func pressOutlivesTheLesson() throws {
    var gate = PracticeGate()
    let practised = gate.passes(try click(down: true), practising: true)
    let press = [try move(held: .left), try click(down: false), try click(down: true), try move(held: .left)]
    let all = press + [try click(down: false)]
    let after = all.map { gate.passes($0, practising: false) }
    #expect(!practised)
    #expect(after == [false, false, true, true, true])
  }

  @Test("a button a mouse presses on the Mac comes up there, practised before it or while it is down")
  func realPressComesUp() throws {
    for practisedFirst in [true, false] {
      var gate = PracticeGate()
      let gone = try [practisedFirst, !practisedFirst].map { gate.passes(try click(down: true), practising: $0) }
      let up = gate.passes(try click(down: false), practising: true)
      #expect(gone == [!practisedFirst, practisedFirst])
      #expect(up)
    }
  }

  @Test("a drag begun for real goes on to its drop as practice starts, and the next move is practice")
  func realDragGoesOn() throws {
    var gate = PracticeGate()
    let pressed = gate.passes(try click(down: true), practising: false)
    let rest = [try move(held: .left), try click(down: false), try move()].map { gate.passes($0, practising: true) }
    #expect(pressed)
    #expect(rest == [true, true, false])
  }

  @Test("a scroll practised holds back its end and its coast after the lesson, and a new one goes")
  func scrollOutlivesTheLesson() {
    var gate = PracticeGate()
    let practised = gate.passes(scroll(.began), practising: true)
    let after = [scroll(.ended), scroll(.none, momentum: .changed), scroll(.began), scroll(.changed)]
      .map { gate.passes($0, practising: false) }
    #expect(!practised)
    #expect(after == [false, false, true, true])
  }

  @Test("a scroll begun for real keeps its rest and its coast as practice starts, and the next is practice")
  func realScrollKeepsItsEnd() {
    var gate = PracticeGate()
    let real = gate.passes(scroll(.began), practising: false)
    let rest = [scroll(.changed), scroll(.ended), scroll(.none, momentum: .began), scroll(.none, momentum: .ended)]
      .map { gate.passes($0, practising: true) }
    let next = gate.passes(scroll(.began), practising: true)
    #expect(real)
    #expect(rest == [true, true, true, true])
    #expect(!next)
  }

  @Test("with no lesson everything goes")
  func noLesson() throws {
    var gate = PracticeGate()
    let gone = [try click(down: true), try move(held: .left), try click(down: false), scroll(.began)]
      .map { gate.passes($0, practising: false) }
    #expect(!gone.contains(false))
  }

  private func click(down: Bool) throws -> InputMessage {
    .click(try #require(Click(button: Click.primary, down: down, count: 1, x: 1, y: 1)))
  }

  private func move(held: PointerButtons = []) throws -> InputMessage {
    .pointer(try #require(Pointer(x: 1, y: 1, buttons: held)))
  }

  private func scroll(_ phase: ScrollPhase, momentum: ScrollMomentum = .none) -> InputMessage {
    .scroll(Scroll(dx: 0, dy: 1, lines: false, phase: phase, momentum: momentum))
  }
}
