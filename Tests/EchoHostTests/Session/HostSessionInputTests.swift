import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionInputTests {
  private let keys = SessionFixture.keys

  @Test("nothing the viewer sends is posted until the session this one replaced has let go of everything")
  func inputWaitsForTheOldSession() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let screen = FakeScreen()
    let (letGo, lettingGo) = AsyncStream<Void>.makeStream()
    async let session: Void? = try? HostSession.run(
      host,
      capturing: screen.capturing,
      posting: hands.posting,
      after: { for await _ in letGo {} }
    )
    // The lane is read in order: once the acknowledgement behind it is in, the key before it was judged.
    try await viewer.input.send(SessionFixture.fresh(try #require(Key(code: 1, down: true, modifiers: []))))
    try await viewer.input.send(.frameAck(FrameAck(id: 1, received: 1)))
    await eventually { screen.acknowledged.withLock { $0 } == 1 }
    #expect(hands.posted.withLock { $0 }.isEmpty)
    lettingGo.finish()
    var acknowledged = 1
    while hands.posted.withLock({ $0 }).isEmpty, acknowledged < 1_000 {
      try await viewer.input.send(SessionFixture.fresh(try #require(Key(code: 2, down: true, modifiers: []))))
      try await viewer.input.send(.frameAck(FrameAck(id: 1, received: 1)))
      acknowledged += 1
      await eventually { screen.acknowledged.withLock { $0 } == acknowledged }
    }
    guard case .key(let key) = hands.posted.withLock({ $0 }).first else {
      Issue.record("nothing posted once the old session let go")
      close()
      return
    }
    #expect(key.code == 2)
    close()
    _ = await session
  }

  @Test("the viewer's input is posted in order, and the poster is finished, letting go, when the session ends")
  func input() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    async let session: Void = SessionFixture.run(host, hands: hands)
    // Stamped as a viewer stamps them, so they arrive fresh whatever the clock reads.
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: .command)))
      .stamped(HostTime.now())
    try await viewer.input.send(key)
    let click = InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 1, y: 2)))
      .stamped(HostTime.now())
    try await viewer.input.send(click)
    await eventually { hands.posted.withLock { $0.count } == 2 }
    #expect(hands.posted.withLock { $0 } == [key, click])
    close()
    _ = await session
    #expect(hands.finished.withLock { $0 })
  }

  @Test("input that waited out a stall isn't posted, but the key going up is, so nothing stays down")
  func stalled() async throws {
    let hands = FakeHands()
    try await SessionFixture.visit(hands: hands) { viewer in
      let now = HostTime.now()
      let fresh = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
        .stamped(now)
      let late = InputMessage.key(try #require(Key(code: 2, down: true, modifiers: [])))
        .stamped(now &- 5_000_000_000)
      let up = InputMessage.key(try #require(Key(code: 2, down: false, modifiers: [])))
        .stamped(now &- 5_000_000_000)
      let lateAction = InputMessage.systemAction(SystemActionRequest(.missionControl))
        .stamped(now &- 5_000_000_000)
      for message in [fresh, late, lateAction, up] {
        try await viewer.input.send(message)
      }
      await eventually { hands.posted.withLock { $0.count } == 2 }
      #expect(hands.posted.withLock { $0 } == [fresh, up])
    }
  }

  @Test("typing that waited out a stall is posted where the focus followed hasn't moved since, once ⌘ was let go")
  func stalledTyping() async throws {
    let hands = FakeHands()
    hands.focusPlaced.withLock { $0 = HostTime.now() &- 10_000_000_000 }
    try await SessionFixture.visit(hands: hands) { viewer in
      let now = HostTime.now()
      let command = InputMessage.key(try #require(Key(code: 55, down: true, modifiers: .command)))
        .stamped(now)
      let late = InputMessage.text(try #require(TypedText("a")))
        .stamped(now &- 5_000_000_000)
      for message in [command, .letGo(LetGo()), late] {
        try await viewer.input.send(message)
      }
      await eventually { hands.posted.withLock { $0.count } == 3 }
      #expect(hands.posted.withLock { $0 } == [command, .letGo(LetGo()), late])
    }
  }

  @Test("a ⌘ that waited out a stall isn't posted but held there, for the click after it that came in time")
  func stalledModifier() async throws {
    let hands = FakeHands()
    try await SessionFixture.visit(hands: hands) { viewer in
      let now = HostTime.now()
      let fresh = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
        .stamped(now)
      let late = InputMessage.key(try #require(Key(code: 55, down: true, modifiers: .command)))
        .stamped(now &- 5_000_000_000)
      let click = InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 1, y: 2)))
        .stamped(now)
      for message in [fresh, late, click] {
        try await viewer.input.send(message)
      }
      await eventually { hands.posted.withLock { $0.count } == 2 }
      #expect(hands.posted.withLock { $0 } == [fresh, click])
      #expect(hands.holding.withLock { $0 } == [.command])
    }
  }

  @Test("a paste that waited out a stall leaves its text on the clipboard there, but its ⌘V isn't posted")
  func stalledPaste() async throws {
    let hands = FakeHands()
    try await SessionFixture.visit(hands: hands) { viewer in
      let now = HostTime.now()
      let fresh = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
        .stamped(now)
      let text = try #require(ClipboardText("copied here"))
      let key = try #require(Key(code: 9, down: true, modifiers: .command))
      let late = InputMessage.paste(try #require(PastedText(text, key: key)))
        .stamped(now &- 5_000_000_000)
      // Made after the late one came.
      let pasted = InputMessage.paste(try #require(PastedText(text, key: key)))
        .stamped(now &+ 1_000_000_000)
      for message in [fresh, late, pasted] {
        try await viewer.input.send(message)
      }
      await eventually { hands.posted.withLock { $0.count } == 3 }
      #expect(hands.posted.withLock { $0 } == [fresh, .clipboard(text), pasted])
    }
  }

  @Test("without leave to control this Mac, input is dropped and the viewer is told once")
  func notAllowed() async throws {
    let hands = FakeHands(allowed: false)
    try await SessionFixture.visit(hands: hands) { viewer in
      let key = try #require(Key(code: 1, down: true, modifiers: []))
      try await viewer.input.send(SessionFixture.fresh(key))
      try await viewer.input.send(SessionFixture.fresh(key))
      var notices: [Notice] = []
      while notices.isEmpty {
        if case .notice(let notice) = try await viewer.control.receive() {
          notices.append(notice)
        }
      }
      #expect(notices == [.accessibilityOff])
      #expect(
        hands.posted.withLock { $0 }
          .isEmpty
      )
    }
  }

  @Test("a viewer let to watch only has its input dropped, and is told so once")
  func watchOnly() async throws {
    let hands = FakeHands()
    try await SessionFixture.visit(hands: hands, controlGrant: Grant(false)) { viewer in
      let key = try #require(Key(code: 1, down: true, modifiers: []))
      try await viewer.input.send(SessionFixture.fresh(key))
      try await viewer.input.send(SessionFixture.fresh(key))
      var notices: [Notice] = []
      while notices.isEmpty {
        if case .notice(let notice) = try await viewer.control.receive() {
          notices.append(notice)
        }
      }
      #expect(notices == [.watchOnly])
      #expect(
        hands.posted.withLock { $0 }
          .isEmpty
      )
    }
  }

  @Test("what a viewer holds is let go of once it has been silent for five seconds, once each silence")
  func silent() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void? = try? HostSession.run(
      host,
      posting: hands.posting,
      pause: { try await clock.sleep(for: $0) },
      elapsed: { clock.now.offset }
    )
    for silence in 1...2 {
      #expect(try await SessionFixture.answered(probe: UInt32(silence), on: viewer))
      for second in 0..<8 {
        await clock.until(asleep: HostSession.recheck)
        #expect(hands.posted.withLock { $0.count } == (second < 5 ? silence - 1 : silence))
        clock.advance(by: HostSession.recheck)
      }
    }
    #expect(hands.posted.withLock { $0 } == [.letGo(LetGo()), .letGo(LetGo())])
    close()
    _ = await session
  }

  @Test("control that comes back is reported without waiting for input, so the viewer can take control again")
  func controlBack() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(allowed: false)
    async let session: Void? = try? HostSession.run(host, posting: hands.posting, pause: { _ in await Task.yield() })
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    try await viewer.input.send(SessionFixture.fresh(key))
    var notices: [Notice] = []
    while notices.count < 1 {
      if case .notice(let notice) = try await viewer.control.receive() {
        notices.append(notice)
      }
    }
    hands.allowed.withLock { $0 = true }
    while notices.count < 2 {
      if case .notice(let notice) = try await viewer.control.receive() {
        notices.append(notice)
      }
    }
    #expect(notices == [.accessibilityOff, .controlBack])
    close()
    _ = await session
  }

  @Test("a screen locked at the start, and its unlocking, are reported; an unlocked start says nothing")
  func locks() async throws {
    let hands = FakeHands()
    hands.lock(true)
    try await SessionFixture.visit(hands: hands) { viewer in
      var notices: [Notice] = []
      while notices.count < 2 {
        if case .notice(let notice) = try await viewer.control.receive() {
          notices.append(notice)
          hands.lock(false)
        }
      }
      #expect(notices == [.locked, .unlocked])
    }
  }

  @Test("what was copied here goes to a viewer that lets go; when macOS would ask first, the viewer hears so once")
  func clipboard() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let text = try #require(ClipboardText("from the shared Mac"))
    hands.copies.withLock { $0 = [.text(text), .notAllowed, .notAllowed] }
    async let session: Void = SessionFixture.run(host, hands: hands)
    var received: [ControlMessage] = []
    for _ in 0..<3 {
      let left = hands.copies.withLock { $0.count }
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.copies.withLock { $0.count } < left }
    }
    try await viewer.control.send(.clockProbe(ClockProbe(id: 7, sent: 1)))
    while true {
      let message = try await viewer.control.receive()
      if case .clockReply = message {
        break
      }
      if case .clipboard = message {
        received.append(message)
      } else if case .notice = message {
        received.append(message)
      }
    }
    #expect(received == [.clipboard(text), .notice(.clipboardNotAllowed)])
    close()
    _ = await session
  }

  @Test("a let go with nothing new copied here is answered at once that nothing was copied, with the let goes heard")
  func letGoWithNothingCopied() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.input.send(.letGo(LetGo()))
    while true {
      let message = try await viewer.control.receive()
      if case .nothingCopied(let answer) = message {
        #expect(answer.heard == 1)
        break
      }
    }
    #expect(hands.looks.withLock { $0 } == 1)
    close()
    _ = await session
  }

  @Test("text read here as the screen locks never leaves, and the next copy after unlocking goes")
  func clipboardLockedDuringRead() async throws {
    let hands = FakeHands()
    let first = try #require(ClipboardText("read across the lock"))
    let next = try #require(ClipboardText("after unlocking"))
    hands.copies.withLock { $0 = [.text(first), .text(next)] }
    hands.readsHeld.withLock { $0.on = true }
    try await SessionFixture.visit(hands: hands) { viewer in
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.readsHeld.withLock { $0.waiting.count } == 1 }
      hands.lock(true)
      try await notice(.locked, on: viewer)
      hands.letRead()
      await eventually { hands.copies.withLock { $0.count } == 1 }
      hands.lock(false)
      try await notice(.unlocked, on: viewer)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await nextClipboard(on: viewer) == .clipboard(next))
    }
  }

  @Test("text read here as Accessibility goes off never leaves")
  func clipboardRevokedDuringRead() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let first = try #require(ClipboardText("read as control went"))
    let next = try #require(ClipboardText("after control came back"))
    hands.copies.withLock { $0 = [.text(first), .text(next)] }
    hands.readsHeld.withLock { $0.on = true }
    // Accessibility is checked again on every turn, so its going off and coming back are heard without a clock.
    async let session: Void? = try? HostSession.run(host, posting: hands.posting, pause: { _ in await Task.yield() })
    try await viewer.input.send(.letGo(LetGo()))
    await eventually { hands.readsHeld.withLock { $0.waiting.count } == 1 }
    hands.allowed.withLock { $0 = false }
    try await notice(.accessibilityOff, on: viewer)
    hands.letRead()
    await eventually { hands.copies.withLock { $0.count } == 1 }
    hands.allowed.withLock { $0 = true }
    try await notice(.controlBack, on: viewer)
    try await viewer.input.send(.letGo(LetGo()))
    #expect(try await nextClipboard(on: viewer) == .clipboard(next))
    close()
    _ = await session
  }

  @Test("text read here as Accessibility goes off, before the check each second sees it, never leaves")
  func clipboardRevokedBeforeThePoll() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let text = try #require(ClipboardText("read as control went"))
    hands.copies.withLock { $0 = [.text(text)] }
    hands.readsHeld.withLock { $0.on = true }
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.input.send(.letGo(LetGo()))
    await eventually { hands.readsHeld.withLock { $0.waiting.count } == 1 }
    hands.allowed.withLock { $0 = false }
    hands.letRead()
    await eventually { hands.copies.withLock { $0.isEmpty } }
    await settle()
    try await viewer.control.send(.clockProbe(ClockProbe(id: 3, sent: 1)))
    var heard: [ControlMessage] = []
    while true {
      let message = try await viewer.control.receive()
      if case .clockReply = message {
        break
      }
      heard.append(message)
    }
    #expect(!heard.contains(.clipboard(text)))
    close()
    _ = await session
  }

  @Test("while the screen is locked, a let go reads nothing here, and the copy waits for one after unlocking")
  func clipboardWaitsForUnlock() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("copied while locked"))
    hands.copies.withLock { $0 = [.text(text)] }
    try await SessionFixture.visit(hands: hands) { viewer in
      hands.lock(true)
      try await notice(.locked, on: viewer)
      try await viewer.input.send(.letGo(LetGo()))
      await settle()
      #expect(hands.looks.withLock { $0 } == 0)
      hands.lock(false)
      try await notice(.unlocked, on: viewer)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await nextClipboard(on: viewer) == .clipboard(text))
    }
  }

  // Waits for `wanted` among the notices the viewer hears.
  private func notice(_ wanted: Notice, on viewer: Link) async throws {
    while true {
      if case .notice(let notice) = try await viewer.control.receive(), notice == wanted {
        return
      }
    }
  }

  // The first copy the viewer hears of.
  private func nextClipboard(on viewer: Link) async throws -> ControlMessage {
    while true {
      let message = try await viewer.control.receive()
      if case .clipboard = message {
        return message
      }
    }
  }

  @Test("a viewer let to watch only never gets what was copied here")
  func clipboardWatchOnly() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("secret"))
    hands.copies.withLock { $0 = [.text(text)] }
    try await SessionFixture.visit(hands: hands, controlGrant: Grant(false)) { viewer in
      try await viewer.input.send(.letGo(LetGo()))
      var message = try await viewer.control.receive()
      while case .displays = message {
        message = try await viewer.control.receive()
      }
      #expect(message == .notice(.watchOnly))
      #expect(hands.copies.withLock { $0.count } == 1)
    }
  }

  @Test("a viewer let to watch only hears so at once, before it sends anything")
  func watchOnlyAtStart() async throws {
    try await SessionFixture.visit(controlGrant: Grant(false)) { viewer in
      var notice: Notice?
      while notice == nil {
        if case .notice(let received) = try await viewer.control.receive() {
          notice = received
        }
      }
      #expect(notice == .watchOnly)
    }
  }
}
