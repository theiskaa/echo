import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test("a session given no cap sends none")
  func noCap() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    async let run: Void? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .viewport(viewport))
    close()
    _ = await run
  }

  @Test("a capped session tells the Mac its cap before its first viewport")
  func capFirst() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    session.cap(.thirty)
    async let run: Void? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .frameCap(.thirty))
    #expect(try await told(on: host) == .viewport(viewport))
    close()
    _ = await run
  }

  @Test("focus wanted is told before the first viewport, and the Mac's focus reaches the slot as it comes")
  func focusWanted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let focuses = Told<Focus>()
    let session = try makeSession(focus: { focuses.record($0) }, report: { _ in })
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    session.wantFocus(true)
    async let run: Void? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .focusWanted(FocusWanted(true)))
    #expect(try await told(on: host) == .viewport(viewport))
    let focus = Focus(window: nil, caret: nil, field: .text, turn: 1)
    try await host.control.send(.focus(focus))
    await focuses.until { focuses.all == [focus] }
    close()
    _ = await run
  }

  @Test("a cap changed during a session reaches the Mac at once, the same one again not at all, and 60 as any other")
  func capChanged() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run: Void? = try? session.run(viewer, name: "work")
    session.cap(.fifteen)
    #expect(try await told(on: host) == .frameCap(.fifteen))
    session.cap(.fifteen)
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    #expect(try await told(on: host) == .viewport(viewport))
    session.cap(.sixty)
    #expect(try await told(on: host) == .frameCap(.sixty))
    close()
    _ = await run
  }

  @Test("a shorter quiet time given during a session lets the screen sleep sooner")
  func quietTime() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Told<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock, awake: .screen(quietAfter: .seconds(300))) { reports.record($0) }
    async let run: Void? = try? session.run(viewer, name: "work")
    try await host.video.send(try frame(1, bytes: 2_000, key: true))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    await reports.until { Self.screenAwake(reports) == true }
    session.sleepScreen(after: .seconds(2))
    await second(on: clock)
    #expect(Self.screenAwake(reports) == true)
    await second(on: clock)
    await reports.until { Self.screenAwake(reports) == false }
    close()
    _ = await run
  }

  @Test("a frame as small as a caret's blink doesn't keep the screen lit, and the frame of a typed letter does")
  func smallChange() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Told<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock, awake: .screen(quietAfter: .seconds(300))) { reports.record($0) }
    async let run: Void? = try? session.run(viewer, name: "work")
    try await host.video.send(try frame(1, bytes: 300, key: false))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    #expect(Self.screenAwake(reports) == false)
    try await host.video.send(try frame(2, bytes: 2_500, key: true))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    await reports.until { Self.screenAwake(reports) == true }
    close()
    _ = await run
  }

  // The next thing the session tells the Mac on the control lane that isn't a clock probe. One that never comes holds
  // the test until the suite's time limit cancels the read, which fails it here.
  private func told(on host: Link) async throws -> ControlMessage {
    do {
      while true {
        let message = try await host.control.receive()
        if case .clockProbe = message {
          continue
        }
        return message
      }
    } catch {
      Issue.record("the session told the Mac nothing more")
      throw error
    }
  }

  // A frame of `bytes` that doesn't decode, so the session asks for a key frame once it has taken it in.
  private func frame(_ id: UInt32, bytes: Int, key: Bool) throws -> Frame {
    try #require(
      Frame(
        id: id,
        generation: 1,
        flags: key ? .keyFrame : [],
        qp: 30,
        capturedAt: 1,
        encodedAt: 2,
        parameterSets: [],
        units: Data(count: bytes)
      )
    )
  }

  // Waits until the session asked for a key frame, by when it has taken in the frame that did not decode. A session
  // that never asks holds the test until the suite's time limit cancels the read, which fails it here.
  private func keyFrameAsked(on host: Link) async throws {
    do {
      while true {
        if case .keyFrameRequest = try await host.control.receive() {
          return
        }
      }
    } catch {
      Issue.record("the session never asked for a key frame")
      throw error
    }
  }

  // A second on the session's clock, a quarter at a time, each once its three loops sleep (probes, stats, silence).
  private func second(on clock: ManualClock) async {
    for _ in 0..<4 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    await loopsAsleep(on: clock)
  }

  // Whether the session last said the screen should stay lit; nil before it is connected.
  private static func screenAwake(_ reports: Told<ViewerState>) -> Bool? {
    guard case .connected(let watching) = reports.last else {
      return nil
    }
    return watching.screenAwake
  }
}
