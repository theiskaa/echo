import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionFocusTests {
  private let keys = SessionFixture.keys

  @Test("the cursor is read only while a viewer controls and the Mac is unlocked")
  func pointerRead() async throws {
    let watching = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let watched = FakeHands(readsShape: true)
    let clock = ManualClock()
    async let watchedSession: Void = SessionFixture.run(
      watching.host,
      hands: watched,
      controlGrant: Grant(false),
      on: clock
    )
    for _ in 0..<3 {
      // Only the probes wait on the clock: nothing looks at the pointer for a viewer that may only watch.
      await eventually { clock.sleeping == 1 }
      clock.advance(by: .milliseconds(50))
    }
    #expect(watched.shape.withLock { $0.reads } == 0)
    watching.close()
    _ = await watchedSession

    let hands = FakeHands(readsShape: true)
    let controlled = ManualClock()
    try await SessionFixture.visit(hands: hands, on: controlled) { viewer in
      hands.lock(true)
      _ = try await SessionFixture.next(on: viewer) { if case .notice(.locked) = $0 { true } else { nil } }
      // The probes, the Accessibility check and the pointer wait on the clock.
      await eventually { controlled.sleeping == 3 }
      controlled.advance(by: .milliseconds(50))
      // Locked, the pointer waits a second before it looks again, as the Accessibility check does.
      await controlled.until(asleep: .seconds(1), .seconds(1))
      #expect(hands.shape.withLock { $0.reads } == 0)
      hands.lock(false)
      _ = try await SessionFixture.next(on: viewer) { if case .notice(.unlocked) = $0 { true } else { nil } }
      controlled.advance(by: .seconds(1))
      let shape = try await SessionFixture.next(on: viewer) {
        if case .pointerShape(let shape) = $0 { shape } else { nil }
      }
      #expect(shape == .arrow)
      #expect(hands.shape.withLock { $0.reads } == 1)
    }
  }

  @Test("a shape is sent only when it changed, and none while macOS gives none")
  func pointerChanges() async throws {
    let hands = FakeHands(readsShape: true)
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      for (read, shape) in [PointerShape.arrow, .arrow, .iBeam, nil, .crosshair].enumerated() {
        hands.shape.withLock { $0.now = shape }
        await eventually { clock.sleeping == 3 }
        clock.advance(by: .milliseconds(50))
        await eventually { hands.shape.withLock { $0.reads } == read + 1 }
      }
      var shapes: [PointerShape] = []
      while shapes.last != .crosshair {
        shapes.append(
          try await SessionFixture.next(on: viewer) { if case .pointerShape(let shape) = $0 { shape } else { nil } }
        )
      }
      #expect(shapes == [.arrow, .iBeam, .crosshair])
    }
  }

  @Test("the pointer's shape is read every 50 ms until up to four seconds after the last input, then once a second")
  func pointerHurries() async throws {
    let (hands, clock) = (FakeHands(readsShape: true), ManualClock())
    try await looking(hands, on: clock) { _, wires in
      // Two seconds of reads as control starts, and as much again for the input that comes among them.
      for read in 1...80 {
        await clock.until(asleep: .milliseconds(50))
        if read == 5 {
          wires.cuePointer.yield(.input)
        }
        clock.advance(by: .milliseconds(50))
      }
      for read in 80...82 {
        await clock.until(asleep: .seconds(1))
        #expect(hands.shape.withLock { $0.reads } == read)
        clock.advance(by: .seconds(1))
      }
    }
  }

  @Test("a shape that changes by itself while the viewer rests is told within a second")
  func shapeAtRest() async throws {
    let (hands, clock) = (FakeHands(readsShape: true), ManualClock())
    try await looking(hands, on: clock) { viewer, _ in
      await rest(on: clock)
      let first = try await shape(on: viewer)
      hands.shape.withLock { $0.now = .iBeam }
      clock.advance(by: .seconds(1))
      let next = try await shape(on: viewer)
      #expect([first, next] == [.arrow, .iBeam])
    }
  }

  @Test("the viewer's input ends a rest: the shape it changed is told 50 ms after it, not at the end of the second")
  func inputEndsTheRest() async throws {
    let (hands, clock) = (FakeHands(readsShape: true), ManualClock())
    try await looking(hands, on: clock) { viewer, _ in
      await rest(on: clock)
      let first = try await shape(on: viewer)
      hands.shape.withLock { $0.now = .iBeam }
      try await viewer.input.send(SessionFixture.fresh(try #require(Key(code: 0, down: true, modifiers: []))))
      await clock.until(asleep: .milliseconds(50))
      clock.advance(by: .milliseconds(50))
      let next = try await shape(on: viewer)
      #expect([first, next] == [.arrow, .iBeam])
    }
  }

  // Runs what looks at the pointer beside the input lane's reader, with nothing else on the clock.
  private func looking(
    _ hands: FakeHands,
    on clock: ManualClock,
    _ test: (_ viewer: Link, _ wires: HostSession.Wires) async throws -> Void
  ) async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let session = SessionFixture.made(host, hands: hands, on: clock)
    let wires = HostSession.Wires(gate: InputGate(true))
    let read = try #require(session.posting.pointerShape)
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try? await session.pointer(read, wires) }
      group.addTask { try? await session.input(wires) }
      defer { group.cancelAll() }
      try await test(viewer, wires)
    }
    close()
  }

  // Past the two seconds of reads as control starts, until the next is a second off.
  private func rest(on clock: ManualClock) async {
    for _ in 1...40 {
      await clock.until(asleep: .milliseconds(50))
      clock.advance(by: .milliseconds(50))
    }
    await clock.until(asleep: .seconds(1))
  }

  private func shape(on viewer: Link) async throws -> PointerShape {
    try await SessionFixture.next(on: viewer) { if case .pointerShape(let shape) = $0 { shape } else { nil } }
  }

  @Test("focus is sent only while the viewer wants it or the viewport carries a region, at most ten a second")
  func focus() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let steps: ClosedRange<UInt16> = 1...4
      let focuses = steps.map { step in
        Focus(window: Region(x: 0, y: 0, width: step, height: 1), caret: nil)
      }
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      hands.focus(focuses[0])
      let region = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500, region: region)))
      _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      await eventually { hands.following.withLock { $0 } == [1] }
      hands.focus(focuses[1])
      let first = try await SessionFixture.next(on: viewer) { if case .focus(let focus) = $0 { focus } else { nil } }
      // The probes, the Accessibility check and the gap after a focus wait on the clock.
      await eventually { clock.sleeping == 3 }
      hands.focus(focuses[2])
      hands.focus(focuses[3])
      clock.advance(by: .milliseconds(100))
      let next = try await SessionFixture.next(on: viewer) { if case .focus(let focus) = $0 { focus } else { nil } }
      #expect([first, next] == [focuses[1], focuses[3]])
    }
  }

  @Test("focus never goes the same twice in a row while followed, and none waiting goes once following stopped")
  func focusRepeats() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let steps: ClosedRange<UInt16> = 1...3
      let focuses = steps.map { step in
        Focus(window: Region(x: 0, y: 0, width: step, height: 1), caret: Region(x: step, y: 0, width: 1, height: 1))
      }
      let region = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
      let part = Viewport(display: 1, width: 1000, height: 500, region: region)
      let next = { try await SessionFixture.next(on: viewer) { if case .focus(let focus) = $0 { focus } else { nil } } }
      try await viewer.control.send(.viewport(part))
      await eventually { hands.following.withLock { $0 } == [1] }
      hands.focus(focuses[0])
      #expect(try await next() == focuses[0])
      // The probes, the Accessibility check and the gap after a focus wait on the clock.
      await eventually { clock.sleeping == 3 }
      hands.focus(focuses[1])
      hands.focus(focuses[0])
      clock.advance(by: .milliseconds(100))
      await settle()
      hands.focus(focuses[1])
      #expect(try await next() == focuses[1])
      await eventually { clock.sleeping == 3 }
      hands.focus(focuses[2])
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      await eventually { hands.following.withLock { $0 } == [1, nil] }
      clock.advance(by: .milliseconds(100))
      await settle()
      try await viewer.control.send(.viewport(part))
      await eventually { hands.following.withLock { $0 } == [1, nil, 1] }
      hands.focus(focuses[1])
      await eventually { clock.sleeping == 3 }
      hands.focus(focuses[2])
      clock.advance(by: .milliseconds(100))
      #expect(try await next() == focuses[1])
    }
  }

  @Test("each new picture of the display followed reads its bounds again, which its mode may have changed")
  func boundsReadAgain() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let region = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
      let viewport = Viewport(display: 1, width: 1000, height: 500, region: region)
      try await viewer.control.send(.viewport(viewport))
      await eventually { hands.following.withLock { $0 } == [1] }
      try await viewer.control.send(.viewport(viewport))
      await eventually { hands.following.withLock { $0 } == [1, 1] }
    }
  }

  @Test("this Mac's displays listed anew read the bounds of the display followed again, as it may stand elsewhere")
  func boundsReadAsDisplaysChange() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    defer { close() }
    let hands = FakeHands()
    let session = SessionFixture.made(host, hands: hands)
    let wires = HostSession.Wires(gate: InputGate(true))
    wires.follow.yield(.shown(HostSession.Shown(display: 1, part: true)))
    let listing = Task { try? await session.describe(wires) }
    _ = try await SessionFixture.listing(on: viewer)
    listing.cancel()
    await listing.value
    wires.finish()
    await session.followFocus(wires)
    #expect(hands.following.withLock { $0 } == [1, 1])
  }

  @Test("the focus is followed only while the viewer may control and the screen is unlocked")
  func focusGate() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let region = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500, region: region)))
      await eventually { hands.following.withLock { $0 } == [1] }
      hands.lock(true)
      await eventually { hands.following.withLock { $0 } == [1, nil] }
      hands.lock(false)
      await eventually { hands.following.withLock { $0 } == [1, nil, 1] }
      // The probes and the Accessibility check wait on the clock.
      await eventually { clock.sleeping == 2 }
      hands.allowed.withLock { $0 = false }
      clock.advance(by: .seconds(1))
      await eventually { hands.following.withLock { $0 } == [1, nil, 1, nil] }
    }
  }

  @Test("focus wanted is followed with no region, and only then does a click posted bring one look a moment later")
  func focusWanted() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let up = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 0, y: 0)))
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      try await viewer.input.send(up.stamped(HostTime.now()))
      // The move is posted only once all the click brings is done with, so the click is over before focus is wanted.
      let move = InputMessage.pointer(try #require(Pointer(x: 0, y: 0, buttons: [])))
      try await viewer.input.send(move.stamped(HostTime.now()))
      await eventually { hands.posted.withLock { $0.count } == 2 }
      try await viewer.control.send(.focusWanted(FocusWanted(true)))
      await eventually { hands.following.withLock { $0 } == [1] }
      // The probes and the Accessibility check wait on the clock; the look after the click joins them.
      await eventually { clock.sleeping == 2 }
      try await viewer.input.send(up.stamped(HostTime.now()))
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(100))
      await eventually { hands.focusLooks.withLock { $0 } == [.click(x: 0, y: 0)] }
      try await viewer.control.send(.focusWanted(FocusWanted(false)))
      await eventually { hands.following.withLock { $0 } == [1, nil] }
    }
  }

  @Test("the look a paste brings waits until the input queued before it, as a drop, has gone, then a moment more")
  func lookAfterQueuedInput() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      try await viewer.control.send(.focusWanted(FocusWanted(true)))
      await eventually { hands.following.withLock { $0 } == [1] }
      await eventually { clock.sleeping == 2 }
      hands.holdQueue()
      let key = try #require(Key(code: 9, down: true, modifiers: .command))
      let text = try #require(ClipboardText("copied here"))
      let paste = InputMessage.paste(try #require(PastedText(text, key: key)))
      try await viewer.input.send(paste.stamped(HostTime.now()))
      await eventually { hands.queueWaits == 1 }
      #expect(clock.sleeping == 2)
      hands.letQueueGo()
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(100))
      await eventually { hands.focusLooks.withLock { $0 } == [.keys] }
    }
  }

  @Test("a click that came as the screen locked, before the session heard of it, brings no look, though it unlocks")
  func noLookForALockedClick() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
    let locked = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 0, y: 0)))
    let after = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 5, y: 0)))
    try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
    _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
    try await viewer.control.send(.focusWanted(FocusWanted(true)))
    await eventually { hands.following.withLock { $0 } == [1] }
    await eventually { clock.sleeping == 2 }
    // Posting knows of the lock, which drops the click; the session's gate hasn't heard of it yet.
    hands.lockState.withLock { $0 = (true, 1) }
    try await viewer.input.send(locked.stamped(HostTime.now()))
    await eventually { hands.posted.withLock { $0.count } == 1 }
    hands.lockState.withLock { $0 = (false, 1) }
    try await viewer.input.send(after.stamped(HostTime.now()))
    // Looks are made in turn, each after its own wait: one for the click while locked would be the first.
    await eventually { clock.sleeping == 3 }
    clock.advance(by: .milliseconds(100))
    await eventually { hands.focusLooks.withLock { !$0.isEmpty } }
    #expect(hands.focusLooks.withLock { $0 } == [.click(x: 5, y: 0)])
    close()
    _ = await session
  }

  @Test("no look at the focus follows a click posted while locked, though the screen unlocks just after it")
  func noLookAcrossAnUnlockBehindAClick() async throws {
    let hands = FakeHands()
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let locked = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 0, y: 0)))
      let after = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 5, y: 0)))
      try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      try await viewer.control.send(.focusWanted(FocusWanted(true)))
      await eventually { hands.following.withLock { $0 } == [1] }
      await eventually { clock.sleeping == 2 }
      // Posting knows of the lock, which drops the click, and unlocks right behind it, before anything else is asked.
      hands.lockState.withLock { $0 = (true, 1) }
      hands.afterPost.withLock { $0 = { hands.lockState.withLock { $0 = (false, 1) } } }
      try await viewer.input.send(locked.stamped(HostTime.now()))
      await eventually { hands.posted.withLock { $0.count } == 1 }
      try await viewer.input.send(after.stamped(HostTime.now()))
      // Looks are made in turn, each after its own wait: one for the click while locked would be the first.
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(100))
      await eventually { hands.focusLooks.withLock { !$0.isEmpty } }
      #expect(hands.focusLooks.withLock { $0 } == [.click(x: 5, y: 0)])
    }
  }

  @Test("a system action this Mac couldn't carry out goes back to the viewer as action off, each time")
  func actionOff() async throws {
    let hands = FakeHands()
    try await SessionFixture.visit(hands: hands) { viewer in
      hands.refuse(.notificationCenter)
      hands.refuse(.notificationCenter)
      let refused = { (message: ControlMessage) -> ActionOff? in
        if case .actionOff(let off) = message { off } else { nil }
      }
      let first = try await SessionFixture.next(on: viewer, refused)
      let second = try await SessionFixture.next(on: viewer, refused)
      #expect([first, second] == [ActionOff(.notificationCenter), ActionOff(.notificationCenter)])
    }
  }

  @Test("a system action refused while the viewer may not control isn't told, and one refused once it may is")
  func actionOffOnlyWhileAllowed() async throws {
    let hands = FakeHands(allowed: false)
    let clock = ManualClock()
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      _ = try await SessionFixture.next(on: viewer) { if case .notice(.accessibilityOff) = $0 { true } else { nil } }
      hands.refuse(.notificationCenter)
      // A round trip on the control lane, so the refusal has been weighed before control comes back.
      #expect(try await SessionFixture.answered(probe: 7, on: viewer))
      hands.allowed.withLock { $0 = true }
      // The probes and the Accessibility check wait on the clock.
      await eventually { clock.sleeping == 2 }
      clock.advance(by: .seconds(1))
      _ = try await SessionFixture.next(on: viewer) { if case .notice(.controlBack) = $0 { true } else { nil } }
      hands.refuse(.showDesktop)
      let told = try await SessionFixture.next(on: viewer) { if case .actionOff(let off) = $0 { off } else { nil } }
      #expect(told == ActionOff(.showDesktop))
    }
  }
}
