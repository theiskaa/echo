import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// How a held key repeats on the shared Mac goes only to a viewer that asked, and a viewer asks only a shared Mac that
/// welcomed it again: so neither ever sends the other a kind a build from before would end the session on.
@Suite(.timeLimit(.minutes(1)))
struct KeyRepeatAskTests {
  private let seal = TestSeal.make()
  private let hostKey = KeyHash.sample("work")
  private let quick = KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000)

  private func session(heard: Recorder<KeyRepeatPace>) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      device: .iPhone,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      keyRepeat: { heard.record($0) },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
  }

  // The next `count` keys the shared Mac reads, past any other input.
  private static func keys(_ count: Int, on host: Link) async throws(LinkError) -> [Key] {
    var keys: [Key] = []
    while keys.count < count {
      if case .key(let key) = try await host.input.receive() {
        keys.append(key)
      }
    }
    return keys
  }

  // The viewer's side of a visit to a Mac it knows: let in, then its session.
  private static func visit(_ link: Link, with session: ViewerSession) async throws(LinkError) {
    _ = try await Admission.enter(
      link,
      calling: "work",
      as: "iPhone",
      device: .iPhone,
      knowsMac: true,
      pause: ManualClock.never
    ) { _ in
      true
    }
    try await session.run(link, name: "work")
  }

  // The shared Mac's side for a viewer it knows, which may control it: let in, then its session, its key repeat read
  // by `read`, until `ended`.
  private static func serve(
    _ link: Link,
    ended: AsyncStream<Closing>,
    read: @escaping @Sendable () async -> KeyRepeatPace
  ) async throws(LinkError) {
    let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    _ = try await Admission.admit(link, as: "work", paired: true, approval: known, pause: ManualClock.never)
    var posting = Posting.still
    posting.keyRepeat = read
    try await HostSession.run(
      link,
      capturing: .still,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in }
    )
  }

  // What the viewer sends on the control lane until it answers a clock probe: its reader takes what comes in order, and
  // asks as it reads a welcome, so by its reply everything before was read and any ask sent.
  private func heard(on host: Link) async throws -> [ControlMessage] {
    try await host.control.send(.clockProbe(ClockProbe(id: 9, sent: 1)))
    var heard: [ControlMessage] = []
    while true {
      let message = try await host.control.receive()
      if case .clockReply(let reply) = message, reply.id == 9 {
        return heard
      }
      heard.append(message)
    }
  }

  @Test("a viewer let in by a shared Mac of this build asks once, and hears how a held key repeats there")
  func askedAndTold() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let heard = Recorder<KeyRepeatPace>()
    let session = session(heard: heard)
    let pace = try #require(quick)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, ended: ended) { pace }
    await eventually { heard.all == [pace] }
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }

  @Test(
    "a viewer never asks the oldest shared Mac it must work with, and a held key's down, repeat and up are all it reads"
  )
  func olderMacNeverAsked() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: hostKey,
      hostReads: OlderBuild.controlKinds,
      hostInputReads: OlderBuild.inputKinds
    )
    let heard = Recorder<KeyRepeatPace>()
    let session = session(heard: heard)
    async let watching: Void? = try? Self.visit(viewer, with: session)
    try await host.welcome(as: "work")
    try await host.control.send(.routes(Routes(firstOf: [])))
    let down = try #require(Key(code: 51, down: true, modifiers: []))
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    // Read as that build reads: an ask, or input it doesn't read, would be refused here, and the test end on it. The
    // up goes once the repeat has arrived, as a repeat still waiting at a key's up is dropped.
    session.send(.key(down))
    session.sendRepeat(down)
    var keys = try await Self.keys(2, on: host)
    session.send(.key(up))
    keys += try await Self.keys(1, on: host)
    // Each read stamped with when it was sent, so only which key and which way are compared.
    #expect(keys.map(\.code) == [51, 51, 51])
    #expect(keys.map(\.down) == [true, true, false])
    let asks = try await self.heard(on: host)
    #expect(!asks.contains(.keyRepeatWanted(KeyRepeatWanted())))
    close()
    _ = await watching
    #expect(heard.all.isEmpty)
  }

  @Test("a shared Mac never tells a viewer from before the ask how keys repeat, nor reads it, though it presses keys")
  func olderViewerNeverTold() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: hostKey,
      viewerReads: OlderBuild.controlKinds
    )
    let reads = Mutex(0)
    let pace = try #require(quick)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let shared: Void? = try? Self.serve(host, ended: ended) {
      reads.withLock { $0 += 1 }
      return pace
    }
    try await viewer.control.send(.hello(Hello(name: "iPhone", device: .mac)))
    for down in [true, false, true] {
      let key = try #require(Key(code: 51, down: down, modifiers: []))
      try await viewer.input.send(.key(key))
    }
    // Read as that build reads, to the session's end: anything else would be refused here, and the test end on it.
    try await viewer.control.send(.clockProbe(ClockProbe(id: 9, sent: 1)))
    var answered = false
    while !answered {
      if case .clockReply(let reply) = try await viewer.control.receive() {
        answered = reply.id == 9
      }
    }
    end.yield(.goodbye)
    var heard: [ControlMessage] = []
    while heard.last != .notice(.ended) {
      heard.append(try await viewer.control.receive())
    }
    close()
    _ = await shared
    #expect(reads.withLock { $0 } == 0)
  }
}
