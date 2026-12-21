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
    ViewerSession.sample(seal: seal, name: "iPhone", device: .iPhone, tailnetMacs: tailnetMacs)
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
    try await HostSession.run(link, ended: ended, routes: { routes }, tailnetMacs: { macs })
  }

  private static let display = DisplayInfo.retina(id: 1, name: "", width: 32, height: 32)

  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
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
    async let watching: Void? = try? session.visitWork(on: viewer)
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
    async let watching: Void? = try? session.visitWork(on: viewer)
    try await host.welcome(as: "work")
    try await host.control.send(.displays(Displays(firstOf: [Self.display])))
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    // Read as that build reads: an ask would be refused here, and the test would end on it.
    _ = try await host.saidUntilAnswered()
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
    async let watching: Void? = try? session.visitWork(on: viewer)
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
    _ = try await host.saidUntilAnswered()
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
    let heard = try await host.saidUntilAnswered()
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
    let heard = try await host.saidUntilAnswered()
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
    _ = try await host.saidUntilAnswered()
    #expect(kept.all == [[studio]])
    close()
    _ = await watching
  }
}
