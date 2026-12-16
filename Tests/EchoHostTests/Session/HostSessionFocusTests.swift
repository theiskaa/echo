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
    async let watchedSession: Void = SessionFixture.run(watching.host, hands: watched, mayControl: false, on: clock)
    for _ in 0..<3 {
      // Only the probes wait on the clock: nothing looks at the pointer for a viewer that may only watch.
      await eventually { clock.sleeping == 1 }
      clock.advance(by: .milliseconds(50))
    }
    #expect(watched.shape.withLock { $0.reads } == 0)
    watching.close()
    _ = await watchedSession

    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsShape: true)
    let controlled = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: controlled)
    hands.lock(true)
    _ = try await SessionFixture.next(on: viewer) { if case .notice(.locked) = $0 { true } else { nil } }
    // The probes, the Accessibility check and the pointer wait on the clock.
    await eventually { controlled.sleeping == 3 }
    controlled.advance(by: .milliseconds(50))
    await eventually { controlled.sleeping == 3 }
    #expect(hands.shape.withLock { $0.reads } == 0)
    hands.lock(false)
    _ = try await SessionFixture.next(on: viewer) { if case .notice(.unlocked) = $0 { true } else { nil } }
    controlled.advance(by: .seconds(1))
    let shape = try await SessionFixture.next(on: viewer) {
      if case .pointerShape(let shape) = $0 { shape } else { nil }
    }
    #expect(shape == .arrow)
    #expect(hands.shape.withLock { $0.reads } == 1)
    close()
    _ = await session
  }

  @Test("a shape is sent only when it changed")
  func pointerChanges() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsShape: true)
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
    for (read, shape) in [PointerShape.arrow, .arrow, .iBeam].enumerated() {
      hands.shape.withLock { $0.now = shape }
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(50))
      await eventually { hands.shape.withLock { $0.reads } == read + 1 }
    }
    var shapes: [PointerShape] = []
    while shapes.last != .iBeam {
      shapes.append(
        try await SessionFixture.next(on: viewer) { if case .pointerShape(let shape) = $0 { shape } else { nil } }
      )
    }
    #expect(shapes == [.arrow, .iBeam])
    close()
    _ = await session
  }

  @Test("focus is sent only while the viewer wants it or the viewport carries a region, at most ten a second")
  func focus() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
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
    close()
    _ = await session
  }

  @Test("focus never goes the same twice in a row while followed, and none waiting goes once following stopped")
  func focusRepeats() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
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
    close()
    _ = await session
  }

  @Test("each new picture of the display followed reads its bounds again, which its mode may have changed")
  func boundsReadAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
    let region = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
    let viewport = Viewport(display: 1, width: 1000, height: 500, region: region)
    try await viewer.control.send(.viewport(viewport))
    await eventually { hands.following.withLock { $0 } == [1] }
    try await viewer.control.send(.viewport(viewport))
    await eventually { hands.following.withLock { $0 } == [1, 1] }
    close()
    _ = await session
  }

  @Test("the focus is followed only while the viewer may control and the screen is unlocked")
  func focusGate() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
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
    close()
    _ = await session
  }

  @Test("focus wanted is followed with no region, and only then does a click posted bring one look a moment later")
  func focusWanted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
    let up = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 0, y: 0)))
    try await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
    _ = try await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
    try await viewer.input.send(up.stamped(HostTime.now()))
    await eventually { hands.posted.withLock { $0.count } == 1 }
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
    close()
    _ = await session
  }

  @Test("the look a paste brings waits until the input queued before it, as a drop, has gone, then a moment more")
  func lookAfterQueuedInput() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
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
    close()
    _ = await session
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
    let looked = { hands.focusLooks.withLock { $0.contains(.click(x: 5, y: 0)) } }
    // Each look waits its moment in turn: the one for the click after the unlock comes last.
    while !looked() {
      await eventually { clock.sleeping == 3 || looked() }
      clock.advance(by: .milliseconds(100))
    }
    #expect(hands.focusLooks.withLock { $0 } == [.click(x: 5, y: 0)])
    close()
    _ = await session
  }

  @Test("no look at the focus follows a click posted while locked, though the screen unlocks just after it")
  func noLookAcrossAnUnlockBehindAClick() async throws {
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
    // Posting knows of the lock, which drops the click, and unlocks right behind it, before anything else is asked.
    hands.lockState.withLock { $0 = (true, 1) }
    hands.afterPost.withLock { $0 = { hands.lockState.withLock { $0 = (false, 1) } } }
    try await viewer.input.send(locked.stamped(HostTime.now()))
    await eventually { hands.posted.withLock { $0.count } == 1 }
    try await viewer.input.send(after.stamped(HostTime.now()))
    let looked = { hands.focusLooks.withLock { $0.contains(.click(x: 5, y: 0)) } }
    while !looked() {
      await eventually { clock.sleeping == 3 || looked() }
      clock.advance(by: .milliseconds(100))
    }
    #expect(hands.focusLooks.withLock { $0 } == [.click(x: 5, y: 0)])
    close()
    _ = await session
  }

  @Test("a system action this Mac couldn't carry out goes back to the viewer as action off, each time")
  func actionOff() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    async let session: Void = SessionFixture.run(host, hands: hands)
    hands.refuse(.notificationCenter)
    hands.refuse(.notificationCenter)
    let refused = { (message: ControlMessage) -> ActionOff? in
      if case .actionOff(let off) = message { off } else { nil }
    }
    let first = try await SessionFixture.next(on: viewer, refused)
    let second = try await SessionFixture.next(on: viewer, refused)
    #expect([first, second] == [ActionOff(.notificationCenter), ActionOff(.notificationCenter)])
    close()
    _ = await session
  }

  @Test("a system action refused while the viewer may not control isn't told, and one refused once it may is")
  func actionOffOnlyWhileAllowed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(allowed: false)
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, hands: hands, on: clock)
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
    close()
    _ = await session
  }
}
