import EchoWire
import Testing

@testable import EchoViewer

/// The pointer's moves paced to the screen's refresh, on times the test gives.
struct MovePacingTests {
  private let refresh = MovePacing.refresh

  @Test("a move goes at once after a pause, and one sooner waits for the refresh, the newest taking its place")
  func onePerRefresh() throws {
    var pacing = MovePacing()
    let first = try move(1)
    let firstStep = pacing.moved(first, at: .zero)
    let soon = pacing.moved(try move(2), at: .milliseconds(2))
    let newer = pacing.moved(try move(3), at: .milliseconds(5))
    let early = pacing.woke(at: .milliseconds(6))
    let due = pacing.woke(at: refresh)
    let after = pacing.moved(try move(4), at: refresh * 3)
    #expect(firstStep == .goes)
    #expect(soon == .waits(until: refresh))
    #expect(newer == .waits(until: refresh))
    #expect(early.move == nil)
    #expect(early.next == refresh)
    #expect(due.move == (try move(3)))
    #expect(due.next == nil)
    #expect(after == .goes)
  }

  @Test("a move three quarters of a refresh after the last went goes at once, and one sooner waits the whole refresh")
  func threeQuartersOfARefresh() throws {
    var pacing = MovePacing()
    _ = pacing.moved(try move(1), at: .zero)
    _ = pacing.moved(try move(2), at: .milliseconds(4))
    let went = refresh + .milliseconds(2)
    let late = pacing.woke(at: went)
    let sooner = pacing.moved(try move(3), at: went + refresh * 3 / 4 - .microseconds(1))
    let next = pacing.moved(try move(4), at: went + refresh * 3 / 4)
    #expect(late.move == (try move(2)))
    #expect(sooner == .waits(until: went + refresh))
    #expect(next == .goes)
  }

  @Test("the move waiting goes before a button, a scroll's start or a key, and the first move after a press at once")
  func flushedFirst() throws {
    var pacing = MovePacing()
    _ = pacing.moved(try move(1), at: .zero)
    _ = pacing.moved(try move(2), at: .milliseconds(1))
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 2, y: 2)))
    let beforeDown = pacing.before(down, at: .milliseconds(2))
    let dragStart = pacing.moved(try move(3, held: .left), at: .milliseconds(3))
    let dragNext = pacing.moved(try move(4, held: .left), at: .milliseconds(4))
    let scroll = InputMessage.scroll(Scroll(dx: 0, dy: 4, lines: false, phase: .began, momentum: .none))
    let beforeScroll = pacing.before(scroll, at: .milliseconds(5))
    let nothingBefore = pacing.before(scroll, at: .milliseconds(6))
    _ = pacing.moved(try move(5, held: .left), at: .milliseconds(7))
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
    let beforeKey = pacing.before(key, at: .milliseconds(8))
    #expect(beforeKey == (try move(5, held: .left)))
    #expect(beforeDown == (try move(2)))
    #expect(dragStart == .goes)
    #expect(dragNext == .waits(until: .milliseconds(3) + refresh))
    #expect(beforeScroll == (try move(4, held: .left)))
    #expect(nothingBefore == nil)
  }

  @Test("the motion's end sends the move waiting at once, and a drop of everything waiting sends it nowhere")
  func flushAndDrop() throws {
    var pacing = MovePacing()
    _ = pacing.moved(try move(1), at: .zero)
    _ = pacing.moved(try move(2), at: .milliseconds(1))
    let ended = pacing.flush(at: .milliseconds(2))
    let again = pacing.flush(at: .milliseconds(3))
    _ = pacing.moved(try move(3), at: .milliseconds(4))
    pacing.dropped()
    let woke = pacing.woke(at: .seconds(1))
    #expect(ended == (try move(2)))
    #expect(again == nil)
    #expect(woke.move == nil)
    #expect(woke.next == nil)
  }

  private func move(_ x: UInt16, held: PointerButtons = []) throws -> InputMessage {
    .pointer(try #require(Pointer(x: x, y: x, buttons: held)))
  }
}
