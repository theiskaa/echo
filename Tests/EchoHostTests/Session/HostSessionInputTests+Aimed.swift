import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

extension HostSessionInputTests {
  @Test(
    "a press aimed at B, overtaken on the control lane by C and B again, is dropped, while its key and release still go"
  )
  func pressOvertaken() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands()
    async let session: Void = SessionFixture.run(host, hands: hands)
    // B starts for the viewport numbered 1, and the viewer presses on its picture.
    try await Self.show(display: 2, ask: 1, to: viewer)
    let sent = HostTime.now() - 400_000_000
    let press = InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10)))
      .stamped(sent)
      .asked(1)
    // C, then B again, overtake the press on the control lane: the Mac shows C as it comes.
    try await Self.show(display: 3, ask: 2, to: viewer)
    try await viewer.input.send(press)
    try await Self.show(display: 2, ask: 3, to: viewer)
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
      .stamped(sent)
    let release = InputMessage.click(try #require(Click(button: 0, down: false, count: 1, x: 10, y: 10)))
      .stamped(sent)
      .asked(1)
    try await viewer.input.send(key)
    try await viewer.input.send(release)
    await eventually { hands.posted.withLock { $0.count } == 2 }
    #expect(hands.posted.withLock { $0 } == [key, release])
    // A press aimed at the start the Mac shows now goes.
    let aimed = InputMessage.click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10)))
      .stamped(HostTime.now())
      .asked(3)
    try await viewer.input.send(aimed)
    await eventually { hands.posted.withLock { $0.count } == 3 }
    #expect(hands.posted.withLock { $0.last } == aimed)
    close()
    _ = await session
  }

  // The viewer asks for `display` at the viewport numbered `ask`, and waits for the Mac's start of it.
  private static func show(display: UInt32, ask: UInt32, to viewer: Link) async throws {
    try await viewer.control.send(.viewport(Viewport(display: display, width: 1600, height: 1000, ask: ask)))
    _ = try await SessionFixture.next(on: viewer) {
      if case .streamStarted(let started) = $0, started.answers == ask { started } else { nil }
    }
  }
}
