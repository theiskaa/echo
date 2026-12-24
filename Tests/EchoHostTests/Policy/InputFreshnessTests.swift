import EchoWire
import Testing

@testable import EchoHost

struct InputFreshnessTests {
  private static let millisecond: UInt64 = 1_000_000
  private static let letter: UInt16 = 0
  private static let tab: UInt16 = 48
  private static let returnKey: UInt16 = 36

  private static func key(down: Bool = true, sent: UInt64) throws -> InputMessage {
    InputMessage.key(try #require(Key(code: 0x31, down: down, modifiers: [])))
      .stamped(sent)
  }

  private static func click(sent: UInt64) throws -> InputMessage {
    InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 1, y: 2)))
      .stamped(sent)
  }

  // Which of these arrivals are posted, in order, where focus here was last placed at `placed`.
  private static func admitted(_ arrivals: [(InputMessage, arrived: UInt64)], placed: UInt64? = nil) -> [Bool] {
    var freshness = InputFreshness()
    return arrivals.map { freshness.admits($0.0, arrived: $0.arrived, placed: placed) }
  }

  // Which of these keys going down are posted, in order, each by its code, with when focus here was last placed as it
  // came; all times in milliseconds.
  private static func admitted(
    _ keys: [(UInt16, sent: UInt64, arrived: UInt64, placed: UInt64)]
  ) throws -> [Bool] {
    var freshness = InputFreshness()
    return try keys.map { code, sent, arrived, placed in
      let down = InputMessage.key(try #require(Key(code: code, down: true, modifiers: [])))
        .stamped(sent * millisecond)
      return freshness.admits(down, arrived: arrived * millisecond, placed: placed * millisecond)
    }
  }

  @Test("input arriving with the link's usual delay is posted, whatever the two clocks read")
  func usual() throws {
    let offset: UInt64 = 9_000_000_000_000
    let steps = UInt64(0)..<20
    let arrivals = try steps.map { step in
      let sent = step * 100 * Self.millisecond
      let delay = (step % 3 == 0 ? 300 : 20) * Self.millisecond
      return (try Self.key(sent: sent), arrived: sent &+ offset &+ delay)
    }
    #expect(Self.admitted(arrivals) == Array(repeating: true, count: 20))
  }

  @Test("input that waited out a stall isn't posted, but a key going up still is, so nothing stays down")
  func stalled() throws {
    let after = 5_000 * Self.millisecond
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (try Self.key(sent: 100 * Self.millisecond), arrived: after),
      (try Self.key(down: false, sent: 200 * Self.millisecond), arrived: after),
      (try Self.key(sent: after), arrived: after + 20 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals) == [true, false, true, true])
  }

  @Test("typing that waited out a stall is posted where focus hasn't moved since it was typed, and nowhere else")
  func stalledTyping() throws {
    let after = 5_000 * Self.millisecond
    let text = InputMessage.text(try #require(TypedText("a")))
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (text.stamped(100 * Self.millisecond), arrived: after),
      (try Self.key(sent: 200 * Self.millisecond), arrived: after),
    ]
    // The text would have come at 120 ms but for the stall.
    #expect(Self.admitted(arrivals, placed: 120 * Self.millisecond) == [true, true, true])
    #expect(Self.admitted(arrivals, placed: 121 * Self.millisecond) == [true, false, false])
    #expect(Self.admitted(arrivals, placed: nil) == [true, false, false])
  }

  @Test("typing that waited out a stall goes on past its own Tab and Return, though focus moved before the rest came")
  func stalledTypingGoesOn() throws {
    let posted = try Self.admitted([
      (Self.letter, sent: 0, arrived: 20, placed: 0),
      (Self.letter, sent: 100, arrived: 5_000, placed: 0),
      (Self.tab, sent: 200, arrived: 5_000, placed: 0),
      (Self.letter, sent: 300, arrived: 5_100, placed: 5_050),
      // The Return, and what comes before its own move, goes where the letter before it went.
      (Self.returnKey, sent: 400, arrived: 5_100, placed: 5_050),
      (Self.letter, sent: 500, arrived: 5_100, placed: 5_050),
      (Self.letter, sent: 600, arrived: 5_200, placed: 5_150),
    ])
    #expect(posted == Array(repeating: true, count: 7))
  }

  @Test("typing that waited out a stall goes where the Tab before it, which came in time, moved focus")
  func stalledTypingAfterATab() throws {
    let posted = try Self.admitted([
      (Self.tab, sent: 1_000, arrived: 1_020, placed: 0),
      (Self.letter, sent: 1_100, arrived: 4_000, placed: 1_140),
      (Self.letter, sent: 1_200, arrived: 4_000, placed: 1_140),
    ])
    #expect(posted == [true, true, true])
    // ⌘ pressed in time too, which may move focus as well but doesn't, changes none of that.
    let tab = InputMessage.key(try #require(Key(code: Self.tab, down: true, modifiers: [])))
    let command = InputMessage.key(try #require(Key(code: 55, down: true, modifiers: .command)))
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (tab.stamped(1_000 * Self.millisecond), arrived: 1_320 * Self.millisecond),
      (command.stamped(1_150 * Self.millisecond), arrived: 1_470 * Self.millisecond),
      (try Self.key(sent: 1_300 * Self.millisecond), arrived: 4_000 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals, placed: 1_430 * Self.millisecond) == [true, true, true, true])
  }

  @Test("typing that waited out a stall stops once focus moves, unless a Tab or Return of its own was just posted")
  func stalledTypingStops() throws {
    let without = try Self.admitted([
      (Self.letter, sent: 0, arrived: 20, placed: 0),
      (Self.letter, sent: 100, arrived: 5_000, placed: 0),
      (Self.letter, sent: 200, arrived: 5_100, placed: 5_050),
    ])
    #expect(without == [true, true, false])
    let longAfter = try Self.admitted([
      (Self.letter, sent: 0, arrived: 20, placed: 0),
      (Self.letter, sent: 100, arrived: 5_000, placed: 0),
      (Self.returnKey, sent: 200, arrived: 5_000, placed: 0),
      (Self.letter, sent: 300, arrived: 5_400, placed: 5_300),
    ])
    #expect(longAfter == [true, true, true, false])
    let before = try Self.admitted([
      (Self.letter, sent: 0, arrived: 20, placed: 0),
      (Self.tab, sent: 1_000, arrived: 1_320, placed: 1_300),
      (Self.letter, sent: 1_100, arrived: 4_000, placed: 1_300),
    ])
    #expect(before == [true, true, false])
    let notPosted = try Self.admitted([
      (Self.letter, sent: 0, arrived: 20, placed: 0),
      (Self.letter, sent: 4_000, arrived: 7_000, placed: 6_000),
      (Self.tab, sent: 6_900, arrived: 9_000, placed: 6_000),
      (Self.letter, sent: 7_100, arrived: 9_100, placed: 9_050),
    ])
    #expect(notPosted == [true, false, false, false])
  }

  @Test("a modifier's own key that came late isn't posted, unless it is Caps Lock, and the key after it still goes")
  func stalledModifier() throws {
    let after = 1_200 * Self.millisecond
    let letter = InputMessage.text(try #require(TypedText("c")))
    // Both sides', Caps Lock and Fn.
    for code: UInt16 in 54...63 {
      let modifier = InputMessage.key(try #require(Key(code: code, down: true, modifiers: .command)))
      let arrivals = [
        (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
        (modifier.stamped(100 * Self.millisecond), arrived: after),
        (letter.stamped(900 * Self.millisecond), arrived: after),
      ]
      #expect(Self.admitted(arrivals) == [true, code == 57, true])
    }
  }

  @Test("a modifier pressed before a click that came too late did isn't posted, and one pressed after it is")
  func modifierAfterALoss() throws {
    let after = 1_200 * Self.millisecond
    let command = InputMessage.key(try #require(Key(code: 55, down: true, modifiers: .command)))
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (try Self.click(sent: 100 * Self.millisecond), arrived: after),
      (command.stamped(800 * Self.millisecond), arrived: after),
      (command.stamped(after), arrived: after + 20 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals) == [true, false, false, true])
  }

  @Test("once a click or typing came too late, nothing typed before it came is posted, however little it waited")
  func typingAfterALoss() throws {
    let after = 1_200 * Self.millisecond
    let losses = [
      (try Self.click(sent: 100 * Self.millisecond), placed: UInt64?.some(0)),
      (try Self.key(sent: 100 * Self.millisecond), placed: nil),
    ]
    for (lost, placed) in losses {
      let arrivals = [
        (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
        (lost, arrived: after),
        (try Self.key(sent: 150 * Self.millisecond), arrived: after),
        (try Self.key(sent: 900 * Self.millisecond), arrived: after),
        (try Self.key(sent: after), arrived: after + 20 * Self.millisecond),
      ]
      #expect(Self.admitted(arrivals, placed: placed) == [true, false, false, false, true])
    }
  }

  @Test("a shortcut made before a click that came too late did isn't posted in its place, nor the typing after it")
  func shortcutAfterALoss() throws {
    let after = 1_200 * Self.millisecond
    let shortcut = InputMessage.key(try #require(Key(code: 9, down: true, modifiers: .command)))
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (try Self.click(sent: 100 * Self.millisecond), arrived: after),
      (shortcut.stamped(800 * Self.millisecond), arrived: after),
      (try Self.key(sent: 900 * Self.millisecond), arrived: after),
      (shortcut.stamped(after), arrived: after + 20 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals, placed: 0) == [true, false, false, false, true])
  }

  @Test("a click that came in time after one that didn't says again where typing goes")
  func clickAfterALoss() throws {
    let after = 1_200 * Self.millisecond
    let arrivals = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (try Self.click(sent: 100 * Self.millisecond), arrived: after),
      (try Self.click(sent: 800 * Self.millisecond), arrived: after),
      (try Self.key(sent: 900 * Self.millisecond), arrived: after),
    ]
    #expect(Self.admitted(arrivals, placed: 0) == [true, false, true, true])
  }

  @Test("a letter typed while ⌘ is held is a shortcut, which is never posted late, until ⌘ comes up")
  func stalledShortcut() throws {
    let after = 5_000 * Self.millisecond
    let command = InputMessage.key(try #require(Key(code: 55, down: true, modifiers: .command)))
    let commandUp = InputMessage.key(try #require(Key(code: 55, down: false, modifiers: [])))
    let letter = InputMessage.text(try #require(TypedText("w")))
    let held = [
      (command.stamped(0), arrived: 20 * Self.millisecond),
      (letter.stamped(100 * Self.millisecond), arrived: after),
    ]
    #expect(Self.admitted(held, placed: 0) == [true, false])
    let heldLate = [
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (command.stamped(50 * Self.millisecond), arrived: after),
      (letter.stamped(100 * Self.millisecond), arrived: after),
    ]
    #expect(Self.admitted(heldLate, placed: 0) == [true, false, false])
    let up = [
      (command.stamped(0), arrived: 20 * Self.millisecond),
      (commandUp.stamped(50 * Self.millisecond), arrived: 70 * Self.millisecond),
      (letter.stamped(100 * Self.millisecond), arrived: after),
    ]
    #expect(Self.admitted(up, placed: 0) == [true, true, true])
  }

  @Test("a clock that wraps around zero between the two Macs is still judged by the delay")
  func wrapped() throws {
    let sent = UInt64.max - 10 * Self.millisecond
    let arrivals = [
      (try Self.key(sent: sent), arrived: 10 * Self.millisecond),
      (try Self.key(sent: sent &+ Self.millisecond), arrived: 11 * Self.millisecond),
      (try Self.key(sent: sent &+ 2 * Self.millisecond), arrived: 3_000 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals) == [true, true, false])
  }

  @Test("a path that becomes slower for good is followed after a minute, but a stall never becomes the usual")
  func renewed() throws {
    var arrivals = [(try Self.key(sent: 0), arrived: 10 * Self.millisecond)]
    var at: UInt64 = 0
    // Relayed now: 900 ms slower, still under the limit, for over a minute.
    for _ in 0...61 {
      at += 1_000 * Self.millisecond
      arrivals.append((try Self.key(sent: at), arrived: at + 910 * Self.millisecond))
    }
    // Another 900 ms is judged against the new path, not the old one; a stall is still late.
    at += 1_000 * Self.millisecond
    arrivals.append((try Self.key(sent: at), arrived: at + 1_810 * Self.millisecond))
    arrivals.append((try Self.key(sent: at), arrived: at + 5_000 * Self.millisecond))
    #expect(Self.admitted(arrivals) == Array(repeating: true, count: 64) + [false])
  }

  @Test("acknowledgements, letting go and copied text are never held back")
  func untimed() {
    let arrivals: [(InputMessage, arrived: UInt64)] = [
      (.letGo(LetGo()), arrived: 0),
      (.frameAck(FrameAck(id: 1, received: 0)), arrived: UInt64.max),
    ]
    #expect(Self.admitted(arrivals) == [true, true])
  }

  @Test("a session's first input is judged against the picture's acknowledgements, so a stall at the start is caught")
  func firstInputJudged() throws {
    var freshness = InputFreshness()
    freshness.heard(FrameAck(id: 1, received: 0), arrived: 20 * Self.millisecond)
    let late = freshness.admits(
      try Self.key(sent: 500 * Self.millisecond),
      arrived: 10_000 * Self.millisecond,
      placed: nil
    )
    let fresh = freshness.admits(
      try Self.key(sent: 10_000 * Self.millisecond),
      arrived: 10_020 * Self.millisecond,
      placed: nil
    )
    #expect([late, fresh] == [false, true])
  }

  @Test("after the viewer's clock jumps, as when its Mac sleeps, input is posted again once a second has gone by")
  func clockJumped() throws {
    let slept = 10_000 * Self.millisecond
    var arrivals = [(try Self.key(sent: 0), arrived: 20 * Self.millisecond)]
    // The viewer's clock stood still for ten seconds, so everything it sends now looks ten seconds late.
    for step: UInt64 in 1...15 {
      let at = slept + step * 100 * Self.millisecond
      arrivals.append((try Self.key(sent: at - slept), arrived: at + 20 * Self.millisecond))
    }
    // The first second after waking is dropped, as a backlog would be; then the new delay is the usual one.
    let expected = [true] + Array(repeating: false, count: 10) + Array(repeating: true, count: 5)
    #expect(Self.admitted(arrivals) == expected)
  }

  @Test("a stall's backlog, arriving all at once, never becomes the usual delay")
  func backlogNotUsual() throws {
    let after = 5_000 * Self.millisecond
    var arrivals = [(try Self.key(sent: 0), arrived: 20 * Self.millisecond)]
    for step: UInt64 in 1...40 {
      arrivals.append((try Self.key(sent: step * 50 * Self.millisecond), arrived: after + step * 1_000))
    }
    #expect(Self.admitted(arrivals) == [true] + Array(repeating: false, count: 40))
  }

  @Test("the end of a scroll gesture or of its coasting is posted even late, so no scroll stays mid-gesture")
  func scrollEnds() throws {
    let ended = InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none))
    let coasted = InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended))
    let moving = InputMessage.scroll(Scroll(dx: 0, dy: 5, lines: false, phase: .changed, momentum: .none))
    let arrivals = [
      (InputMessage.letGo(LetGo()), arrived: 0),
      (try Self.key(sent: 0), arrived: 20 * Self.millisecond),
      (ended.stamped(100 * Self.millisecond), arrived: 5_000 * Self.millisecond),
      (coasted.stamped(100 * Self.millisecond), arrived: 5_000 * Self.millisecond),
      (moving.stamped(100 * Self.millisecond), arrived: 5_000 * Self.millisecond),
    ]
    #expect(Self.admitted(arrivals) == [true, true, true, true, false])
  }
}
