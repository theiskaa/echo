import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// A viewer once let in, against the shared Mac's own session or its side of the link read by hand.
@Suite(.timeLimit(.minutes(1)))
struct TailnetHandoverTests {
  private let seal = TestSeal.make()
  private let hostKey = KeyHash.sample("work")

  private func session(tailnetMacs: (@Sendable (KeyHash, [TailnetMac]) -> Void)?) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      device: .iPhone,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      tailnetMacs: tailnetMacs,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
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

  // The shared Mac's side for a viewer it knows: let in, then its session, with these routes and Macs, until `ended`.
  private static func serve(
    _ link: Link,
    ended: AsyncStream<Closing>,
    routes: [TailnetRoute],
    macs: [TailnetMac]
  ) async throws(LinkError) {
    let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    _ = try await Admission.admit(link, as: "work", paired: true, approval: known, pause: ManualClock.never)
    try await HostSession.run(
      link,
      capturing: .still,
      posting: .still,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in },
      routes: { routes },
      tailnetMacs: { macs }
    )
  }

  private static let display = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 64,
    pixelHeight: 64,
    pointWidth: 32,
    pointHeight: 32
  )

  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  // What the viewer sends on the control lane until it answers a clock probe: its reader takes what comes in order, and
  // asks for the tailnet's Macs as it reads a welcome, so by its reply everything before was read and any ask sent.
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

  @Test(
    "an iPhone viewer let in by the shared Mac hears its tailnet's Macs from its session and keeps them under its key"
  )
  func iPhoneHearsAndKeeps() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let keys = Recorder<KeyHash>()
    let session = session { key, macs in
      keys.record(key)
      kept.record(macs)
    }
    let own = try mac("work", 1)
    let studio = try mac("studio", 2)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, ended: ended, routes: [own.route], macs: [own, studio])
    await eventually { kept.last != nil }
    #expect(kept.all == [[studio]])
    #expect(keys.all == [hostKey])
    end.finish()
    close()
    _ = await watching
    _ = await shared
  }

  @Test("an iPhone viewer never asks a shared Mac from before the ask, which would end the session on it")
  func olderMacNeverAsked() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: hostKey,
      hostReads: OlderBuild.controlKinds
    )
    let session = session { _, _ in }
    async let watching: Void? = try? Self.visit(viewer, with: session)
    try await host.welcome(as: "work")
    try await host.control.send(.displays(Displays(firstOf: [Self.display])))
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    // Read as that build reads: an ask would be refused here, and the test would end on it.
    _ = try await heard(on: host)
    close()
    _ = await watching
  }

  @Test("an iPhone viewer sends the oldest Mac it must work with nothing it refuses, focus wanted and an action too")
  func oldestMacReadsAll() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: hostKey,
      hostReads: OlderBuild.controlKinds,
      hostInputReads: OlderBuild.inputKinds
    )
    let session = session { _, _ in }
    async let watching: Void? = try? Self.visit(viewer, with: session)
    try await host.welcome(as: "work")
    try await host.control.send(.displays(Displays(firstOf: [Self.display])))
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    session.cap(.thirty)
    session.wantFocus(true)
    session.resize(Viewport(display: 1, width: 64, height: 64))
    session.send(.systemAction(SystemActionRequest(.missionControl)))
    // Read as that build reads: anything else would be refused here, and the test would end on it.
    while try await host.control.receive() != .focusWanted(FocusWanted(true)) {}
    while true {
      if case .systemAction = try await host.input.receive() {
        break
      }
    }
    _ = try await heard(on: host)
    close()
    _ = await watching
  }

  @Test("a shared Mac sends a viewer from before the ask only what it reads, its second welcome first")
  func olderViewerReadsAll() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: hostKey,
      viewerReads: OlderBuild.controlKinds
    )
    let own = try mac("work", 1)
    let studio = try mac("studio", 2)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let shared: Void? = try? Self.serve(host, ended: ended, routes: [own.route], macs: [own, studio])
    try await viewer.control.send(.hello(Hello(name: "iPhone", device: .mac)))
    // Read as that build reads, to the session's end: anything else would be refused here, and the test end on it.
    var heard: [ControlMessage] = []
    while heard.last != .routes(Routes(firstOf: [own.route])) {
      heard.append(try await viewer.control.receive())
    }
    await settle()
    end.yield(.goodbye)
    while heard.last != .notice(.ended) {
      heard.append(try await viewer.control.receive())
    }
    close()
    _ = await shared
    let welcome = ControlMessage.welcome(Welcome(name: "work", paired: true))
    #expect(Array(heard.prefix(2)) == [welcome, welcome])
  }

  @Test("a Mac viewer never asks for the tailnet's Macs, so Mac to Mac nothing new goes")
  func macNeverAsks() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: hostKey)
    let session = session(tailnetMacs: nil)
    async let watching: Void? = try? session.run(viewer, name: "work")
    try await host.welcomeAgain(as: "work")
    let heard = try await heard(on: host)
    #expect(!heard.contains(.tailnetWanted(TailnetWanted())))
    close()
    _ = await watching
  }

  // Reads the shared Mac's side of the control lane until the viewer's ask comes.
  private func asked(on host: Link) async throws {
    while try await host.control.receive() != .tailnetWanted(TailnetWanted()) {}
  }

  @Test(
    "an iPhone viewer asks once, however often it is welcomed, and takes only the first answer after its ask and the routes"
  )
  func onlyFirstAnswer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let session = session { _, macs in kept.record(macs) }
    async let watching: Void? = try? session.run(viewer, name: "work")
    let early = [try mac("early", 4)]
    let first = [try mac("studio", 2)]
    let later = [try mac("other", 3)]
    // Sent before the ask is read and before any routes: an answer the viewer never takes.
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: early)))
    try await host.welcomeAgain(as: "work")
    try await asked(on: host)
    try await host.welcomeAgain(as: "work")
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: first)))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: later)))
    try await host.welcomeAgain(as: "work")
    let heard = try await heard(on: host)
    #expect(!heard.contains(.tailnetWanted(TailnetWanted())))
    #expect(kept.all == [first])
    close()
    _ = await watching
  }

  @Test("an answer before the routes, even after the ask, is not taken, so the shared Mac never lists itself")
  func notBeforeRoutes() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let session = session { _, macs in kept.record(macs) }
    async let watching: Void? = try? session.run(viewer, name: "work")
    let own = try mac("work", 1)
    let studio = try mac("studio", 2)
    try await host.welcomeAgain(as: "work")
    try await asked(on: host)
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [own, studio])))
    try await host.control.send(.routes(Routes(firstOf: [own.route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [own, studio])))
    _ = try await heard(on: host)
    #expect(kept.all == [[studio]])
    close()
    _ = await watching
  }
}
