import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionPictureTests {
  private let keys = SessionFixture.keys

  @Test("the displays go first, and again whenever they change")
  func displaysAgain() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      var described = 0
      while described < 2 {
        if case .displays = try await viewer.control.receive() {
          described += 1
          if described == 1 {
            screen.displaysChanged()
          }
        }
      }
      #expect(described == 2)
    }
  }

  @Test("a picture that stopped itself and may run again starts for what the viewer last showed, by itself")
  func restartsByItself() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      let viewport = Viewport(display: 1, width: 1600, height: 1000)
      try await viewer.control.send(.viewport(viewport))
      let first = try await SessionFixture.next(on: viewer) {
        if case .streamStarted(let started) = $0 { started } else { nil }
      }
      #expect(screen.starts.withLock { $0 } == 1)
      screen.mayRestart()
      let again = try await SessionFixture.next(on: viewer) {
        if case .streamStarted(let started) = $0 { started } else { nil }
      }
      #expect(screen.starts.withLock { $0 } == 2)
      #expect(again == first)
    }
  }

  @Test("each start names the viewport it was made for, and a start made again by itself names the last one")
  func startsAnswer() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      var answers: [UInt32] = []
      for ask: UInt32 in [7, 8] {
        try await viewer.control.send(.viewport(Viewport(display: 1, width: 1600, height: 1000, ask: ask)))
        let started = try await SessionFixture.next(on: viewer) {
          if case .streamStarted(let started) = $0 { started } else { nil }
        }
        answers.append(started.answers)
      }
      screen.mayRestart()
      let again = try await SessionFixture.next(on: viewer) {
        if case .streamStarted(let started) = $0 { started } else { nil }
      }
      answers.append(again.answers)
      #expect(answers == [7, 8, 8])
    }
  }

  @Test(
    "a start's place stays on a new size or part of the same display, grows with each other display captured, B, C, B"
  )
  func places() async throws {
    let screen = FakeScreen()
    let hands = FakeHands()
    try await SessionFixture.visit(screen: screen, hands: hands) { viewer in
      let part = Region(x: 0, y: 0, width: 32768, height: 32768)
      let asked = [
        Viewport(display: 2, width: 1600, height: 1000, ask: 1),
        Viewport(display: 2, width: 1200, height: 800, ask: 2),
        Viewport(display: 2, width: 1200, height: 800, region: part, ask: 3),
        Viewport(display: 3, width: 1200, height: 800, ask: 4),
        Viewport(display: 2, width: 1200, height: 800, ask: 5),
      ]
      var places: [UInt32] = []
      for viewport in asked {
        places.append(try await Self.place(of: viewport, on: viewer))
      }
      #expect(places == [1, 1, 1, 2, 3])
      #expect(hands.places.withLock { $0 } == places)
      // B goes: asked for again, capture picks A in its place, which is another place, though B was asked; input is
      // posted on A, the display captured.
      screen.picks.withLock { $0[2] = 1 }
      #expect(try await Self.place(of: asked[4], on: viewer) == 4)
      #expect(hands.shown.withLock { $0 } == [2, 2, 2, 3, 2, 1])
      #expect(hands.places.withLock { $0 } == [1, 1, 1, 2, 3, 4])
      let started = screen.started.withLock { $0 }
      #expect(started.allSatisfy { $0.ask == 0 })
    }
  }

  // The place the start the Mac makes for `viewport` says.
  private static func place(of viewport: Viewport, on viewer: Link) async throws -> UInt32 {
    try await viewer.control.send(.viewport(viewport))
    return try await SessionFixture.next(on: viewer) {
      if case .streamStarted(let started) = $0, started.answers == viewport.ask { started.place } else { nil }
    }
  }

  @Test("a key frame the viewer asks for reaches the picture, for the stream it names")
  func keyFrameAsked() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      try await viewer.control.send(.keyFrameRequest(KeyFrameRequest(generation: 3)))
      await eventually { screen.keyFrames.withLock { $0 } == [3] }
      #expect(screen.keyFrames.withLock { $0 } == [3])
    }
  }

  @Test("the frame cap a viewer asks for reaches the picture")
  func frameCap() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      try await viewer.control.send(.frameCap(.fifteen))
      await eventually { screen.caps.withLock { $0 } == [.fifteen] }
    }
  }

  @Test("the viewport starts the picture, frames go out in order, and every acknowledgement reaches the picture")
  func picture() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    async let session: Void = SessionFixture.run(host, screen: screen)
    guard case .displays = try await viewer.control.receive() else {
      Issue.record("no displays")
      return
    }
    try await viewer.control.send(.viewport(Viewport(display: 1, width: 1728, height: 1117)))
    guard case .streamStarted(let started) = try await viewer.control.receive() else {
      Issue.record("no stream")
      return
    }
    #expect(started.width == 1728)
    screen.send(isKey: true)
    screen.send(isKey: false)
    let first = try await viewer.video.receive()
    let second = try await viewer.video.receive()
    #expect(first.flags == .keyFrame)
    #expect(second.id == first.id + 1)
    try await viewer.input.send(.frameAck(FrameAck(id: first.id, received: 1)))
    await eventually { screen.acknowledged.withLock { $0 } == 1 }
    close()
    _ = await session
  }

  @Test("a frame too large for the wire is dropped and the picture is told, so it never waits for it")
  func tooLarge() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      screen.send(isKey: true, units: Data(count: Lane.video.longest + 1))
      screen.send(isKey: true)
      let next = try await viewer.video.receive()
      #expect(screen.dropped.withLock { $0 } == [next.id - 1])
    }
  }

  @Test("a picture that stops after it started is reported to the viewer")
  func stopped() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      screen.stop(with: .pictureFailed)
      var notice: Notice?
      while notice == nil {
        if case .notice(let sent) = try await viewer.control.receive() {
          notice = sent
        }
      }
      #expect(notice == .pictureFailed)
    }
  }

  @Test("a first listing of the displays that fails is tried again, so the viewer gets them once it works")
  func listedAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    screen.failedListings.withLock { $0 = 1 }
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, screen: screen, on: clock)
    var failed = false
    while !failed {
      if case .notice(.pictureFailed) = try await viewer.control.receive() {
        failed = true
      }
    }
    await eventually { clock.sleeping >= 2 }
    clock.advance(by: .seconds(1))
    var listed = false
    while !listed {
      if case .displays = try await viewer.control.receive() {
        listed = true
      }
    }
    close()
    _ = await session
    #expect(listed)
  }

  @Test("a listing that fails once a display was found is tried again with nothing told, as the picture runs on")
  func listedAgainQuietly() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, screen: screen, on: clock)
    _ = try await SessionFixture.listing(on: viewer)
    screen.failedListings.withLock { $0 = 1 }
    screen.displaysChanged()
    // Beside Accessibility's own wait, as long.
    await clock.until(asleep: HostSession.recheck, HostSession.recheck)
    clock.advance(by: .seconds(1))
    let next = try await SessionFixture.next(on: viewer) { message -> ControlMessage? in
      switch message {
      case .displays, .notice: message
      default: nil
      }
    }
    guard case .displays = next else {
      Issue.record("the viewer was told \(next)")
      return
    }
    close()
    _ = await session
  }

  @Test("a listing with no display, as while the display sleeps, is tried again until the viewer has one to show")
  func listedUntilShown() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    screen.emptyListings.withLock { $0 = 2 }
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, screen: screen, on: clock)
    // Asleep at the start for two listings, then again after a change, as when the lid closes during a session: each
    // time the display comes once the listing is tried again, a second on, and a try that finds the same says nothing.
    // Its wait joins the probes' and Accessibility's.
    var listings = [try await SessionFixture.listing(on: viewer)]
    for _ in 0..<2 {
      await eventually { clock.sleeping == 3 }
      try #require(clock.sleeping == 3)
      clock.advance(by: .seconds(1))
    }
    listings.append(try await SessionFixture.listing(on: viewer))
    screen.emptyListings.withLock { $0 = 1 }
    screen.displaysChanged()
    listings.append(try await SessionFixture.listing(on: viewer))
    await eventually { clock.sleeping == 3 }
    try #require(clock.sleeping == 3)
    clock.advance(by: .seconds(1))
    listings.append(try await SessionFixture.listing(on: viewer))
    #expect(listings == [0, 1, 0, 1])
    close()
    _ = await session
  }

  @Test("a viewport that comes before any display is listed still starts the picture, which finds its display itself")
  func viewportBeforeDisplays() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    screen.emptyListings.withLock { $0 = 1 }
    async let session: Void = SessionFixture.run(host, screen: screen)
    #expect(try await SessionFixture.listing(on: viewer) == 0)
    try await viewer.control.send(.viewport(Viewport(display: 9, width: 1206, height: 784)))
    let started = try await SessionFixture.next(on: viewer) { message -> StreamStarted? in
      guard case .streamStarted(let started) = message else {
        return nil
      }
      return started
    }
    #expect(started.display == 9)
    #expect(screen.starts.withLock { $0 } == 1)
    close()
    _ = await session
  }
}
