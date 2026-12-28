import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

@Suite(.timeLimit(.minutes(1)))
struct InputOutboxTests {
  @Test("a waiting pointer move is replaced by a newer one, but never jumps a key, and acknowledgements stay")
  func merges() async throws {
    let outbox = InputOutbox()
    let first = try #require(Pointer(x: 1, y: 1, buttons: []))
    let second = try #require(Pointer(x: 2, y: 2, buttons: []))
    let third = try #require(Pointer(x: 3, y: 3, buttons: []))
    let key = try #require(Key(code: 0, down: true, modifiers: []))
    let ack = FrameAck(id: 1, received: 1)
    outbox.put(.pointer(first))
    outbox.put(.pointer(second))
    outbox.put(.key(key))
    outbox.put(.pointer(third))
    outbox.put(.frameAck(ack))
    var sent: [InputMessage] = []
    for _ in 0..<4 {
      if let message = await outbox.next() {
        sent.append(message)
      }
    }
    #expect(sent == [.pointer(second), .key(key), .pointer(third), .frameAck(ack)])
  }

  @Test("a closed outbox ends the reader")
  func closes() async {
    let outbox = InputOutbox()
    outbox.close()
    #expect(await outbox.next() == nil)
  }

  @Test("a waiting pointer move is replaced across acknowledgements queued after it")
  func acrossAcks() async throws {
    let outbox = InputOutbox()
    let first = try #require(Pointer(x: 1, y: 1, buttons: []))
    let second = try #require(Pointer(x: 2, y: 2, buttons: []))
    let ack = FrameAck(id: 1, received: 1)
    outbox.put(.pointer(first))
    outbox.put(.frameAck(ack))
    outbox.put(.pointer(second))
    var sent: [InputMessage] = []
    for _ in 0..<2 {
      if let message = await outbox.next() {
        sent.append(message)
      }
    }
    #expect(sent == [.pointer(second), .frameAck(ack)])
  }

  @Test("replacing what waits drops it, and the replacement goes before anything put after")
  func replaceWaiting() async throws {
    let outbox = InputOutbox()
    outbox.put(.key(try #require(Key(code: 1, down: true, modifiers: []))))
    outbox.replaceWaiting(with: .letGo(LetGo()))
    outbox.put(.key(try #require(Key(code: 2, down: true, modifiers: []))))
    guard case .letGo = await outbox.next(), case .key(let key) = await outbox.next() else {
      Issue.record("the replacement didn't go first")
      return
    }
    #expect(key.code == 2)
  }

  @Test("a move straight after the last waits for the refresh, the newest going once the clock reaches it")
  func pacedToTheRefresh() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    outbox.put(try move(1))
    #expect(await outbox.next() == (try move(1)))
    outbox.put(try move(2))
    outbox.put(try move(3))
    await eventually { clock.sleeping == 1 }
    let got = Recorder<InputMessage>()
    let read = Task {
      let message = await outbox.next()
      message.map(got.record)
      return message
    }
    await eventually { outbox.reads }
    #expect(got.all.isEmpty)
    clock.advance(by: MovePacing.refresh)
    #expect(await read.value == (try move(3)))
  }

  @Test("moves that took a waiting move's place count as sent, so the next after a stall still waits for its refresh")
  func pacedAfterAStall() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    for x in 1...4 {
      outbox.put(try move(UInt16(x)))
      clock.advance(by: .milliseconds(4))
    }
    #expect(await outbox.next() == (try move(4)))
    outbox.put(try move(5))
    await eventually { clock.sleeping == 1 }
    #expect(!outbox.reads)
    let read = Task { await outbox.next() }
    await eventually { outbox.reads }
    clock.advance(by: MovePacing.refresh)
    #expect(await read.value == (try move(5)))
  }

  @Test("closing the outbox ends the wake set for a move held")
  func closeEndsTheWake() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    outbox.put(try move(1))
    _ = await outbox.next()
    outbox.put(try move(2))
    await eventually { clock.sleeping == 1 }
    outbox.close()
    await eventually { clock.sleeping == 0 }
    #expect(await outbox.next() == nil)
  }

  @Test("the move waiting goes at once as the motion ends, and ahead of a button going down")
  func flushedAhead() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    outbox.put(try move(1))
    _ = await outbox.next()
    outbox.put(try move(2))
    outbox.flush()
    #expect(await outbox.next() == (try move(2)))
    outbox.put(try move(3))
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 3, y: 3)))
    outbox.put(down)
    outbox.put(try move(4, held: .left))
    #expect(await outbox.next() == (try move(3)))
    #expect(await outbox.next() == down)
    #expect(await outbox.next() == (try move(4, held: .left)))
  }

  @Test("a let go put in place of what waits drops the move waiting for its refresh too")
  func letGoDropsTheHeldMove() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    outbox.put(try move(1))
    _ = await outbox.next()
    outbox.put(try move(2))
    outbox.replaceWaiting(with: .letGo(LetGo()))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: MovePacing.refresh)
    await settle()
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    outbox.put(.key(key))
    #expect(await outbox.next() == .letGo(LetGo()))
    #expect(await outbox.next() == .key(key))
  }

  @Test("a replay of moves at twice the refresh with presses and scrolls keeps every button and scroll, in order")
  func replayKeepsWhatCounts() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    var put: [InputMessage] = []
    let dragging = 20..<40
    for step in 0..<60 {
      let x = UInt16(step)
      put.append(try move(x, held: dragging.contains(step) ? .left : []))
      if step == 20 {
        put.append(.click(try #require(Click(button: Click.primary, down: true, count: 1, x: x, y: x))))
      }
      if step == 40 {
        put.append(.click(try #require(Click(button: Click.primary, down: false, count: 1, x: x, y: x))))
      }
      if step % 7 == 0 {
        put.append(.scroll(Scroll(dx: 0, dy: Int32(step), lines: false, phase: .changed, momentum: .none)))
      }
    }
    var read: [InputMessage] = []
    for message in put {
      outbox.put(message)
      clock.advance(by: MovePacing.refresh / 2)
      await settle()
    }
    outbox.flush()
    while read.last != put.last, let message = await outbox.next() {
      read.append(message)
    }
    let kept: (InputMessage) -> Bool = { if case .pointer = $0 { false } else { true } }
    #expect(read.filter(kept) == put.filter(kept))
    #expect(read.count < put.count)
    for (index, message) in read.enumerated() where kept(message) && index > 0 {
      let before = put[..<(put.firstIndex(of: message) ?? 0)]
        .last { !kept($0) }
      #expect(read[..<index].last { !kept($0) } == before)
    }
  }

  @Test("a key put while the move held for its refresh goes to a waiting reader still goes, after it")
  func heldMoveAndKeyBothGo() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    outbox.put(try move(1))
    _ = await outbox.next()
    outbox.put(try move(2))
    let read = Task { await outbox.next() }
    await eventually { outbox.reads }
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    outbox.put(.key(key))
    #expect(await read.value == (try move(2)))
    #expect(await outbox.next() == .key(key))
  }

  @Test("while a move and a key wait on a stalled link and newer moves wait for their refresh, the newest goes last")
  func newestLastOnAStall() async throws {
    let clock = ManualClock()
    let outbox = InputOutbox(clock: clock)
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    outbox.put(try move(1))
    outbox.put(.key(key))
    outbox.put(try move(2))
    outbox.put(try move(3))
    outbox.flush()
    #expect(await outbox.next() == (try move(1)))
    #expect(await outbox.next() == .key(key))
    #expect(await outbox.next() == (try move(3)))
    let last = Task { await outbox.next() }
    await eventually { outbox.reads }
    outbox.close()
    #expect(await last.value == nil)
  }

  private func move(_ x: UInt16, held: PointerButtons = []) throws -> InputMessage {
    .pointer(try #require(Pointer(x: x, y: x, buttons: held)))
  }
}
