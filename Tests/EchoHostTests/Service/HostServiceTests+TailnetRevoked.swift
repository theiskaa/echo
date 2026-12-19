import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

/// What a viewer hears of the tailnet through its session as it is stopped, forgotten or no longer allowed while
/// Tailscale answers, read to the link's end so nothing sent is missed.
extension HostServiceTests {
  private static func macs(_ names: [String]) throws -> [TailnetMac] {
    try names.enumerated()
      .map { place, name in
        let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, UInt8(place + 2)]))
        return try #require(TailnetMac(name: name, route: route))
      }
  }

  private static func route() throws -> TailnetRoute {
    try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
  }

  // Reads the viewer's control lane until `wanted` comes, and gives it.
  @discardableResult
  private static func read(_ viewer: Link, until wanted: (ControlMessage) -> Bool) async throws -> ControlMessage {
    while true {
      let message = try await viewer.control.receive()
      if wanted(message) {
        return message
      }
    }
  }

  // Everything the viewer's control lane still holds, read until the link ends.
  private static func rest(of viewer: Link) async -> [ControlMessage] {
    var heard: [ControlMessage] = []
    while let message = try? await viewer.control.receive() {
      heard.append(message)
    }
    return heard
  }

  private static func isMacs(_ message: ControlMessage) -> Bool {
    if case .tailnetMacs = message {
      return true
    }
    return false
  }

  @Test("a viewer stopped while Tailscale answers its ask hears none of the tailnet's Macs")
  func revoked() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: try Self.macs(["studio"]))
    let held = HeldTailnet([answer], heldFrom: 2)
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await Self.read(viewer) { $0 == .routes(Routes(firstOf: answer.routes)) }
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await eventually { held.asked == 2 }
    await service.stopSession()
    held.letGo()
    await settle()
    close()
    await served
    let heard = await Self.rest(of: viewer)
    #expect(!heard.contains(where: Self.isMacs))
  }

  @Test("a viewer forgotten while Tailscale answers its ask hears none of the tailnet's Macs")
  func delayedAnswer() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: try Self.macs(["studio"]))
    let held = HeldTailnet([answer], heldFrom: 2)
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await Self.read(viewer) { $0 == .routes(Routes(firstOf: answer.routes)) }
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await eventually { held.asked == 2 }
    try await service.stopAllowing(viewerKey)
    held.letGo()
    await settle()
    close()
    await served
    let heard = await Self.rest(of: viewer)
    #expect(!heard.contains(where: Self.isMacs))
  }

  @Test("a viewer no longer allowed in the paired list hears none, even with its session not yet told to end")
  func notAllowed() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: try Self.macs(["studio"]))
    let held = HeldTailnet([answer], heldFrom: 2)
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await Self.read(viewer) { $0 == .routes(Routes(firstOf: answer.routes)) }
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await eventually { held.asked == 2 }
    try await store.stopAllowing(viewerKey)
    held.letGo()
    // Time for the answer to reach the session and be sent, were it to be, before the session ends.
    await settle()
    await service.endSession()
    close()
    await served
    let heard = await Self.rest(of: viewer)
    #expect(!heard.contains(where: Self.isMacs))
  }

  @Test("the Macs come from an ask made after the viewer asked, so a Tailscale account left since is never told")
  func accountChanged() async throws {
    let route = try Self.route()
    let first = TailnetAnswer(routes: [route], macs: try Self.macs(["old"]))
    let second = TailnetAnswer(routes: [route], macs: try Self.macs(["new"]))
    let held = HeldTailnet([first, second])
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await Self.read(viewer) { $0 == .routes(Routes(firstOf: [route])) }
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    let told = try await Self.read(viewer, until: Self.isMacs)
    await service.endSession()
    close()
    await served
    #expect(told == .tailnetMacs(TailnetMacs(firstOf: second.macs)))
    #expect(held.asked == 2)
  }

  @Test("a Tailscale that gave no answer is asked nothing more that session, so no Macs go without routes")
  func failedOnce() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: try Self.macs(["studio"]))
    let held = HeldTailnet([nil, answer])
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { held.asked == 1 }
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await settle()
    await service.endSession()
    close()
    await served
    let heard = await Self.rest(of: viewer)
    #expect(!heard.contains(where: Self.isMacs))
    #expect(held.asked == 1)
  }

  @Test("a device waiting for Allow that asks for the tailnet's Macs hears nothing of the tailnet")
  func pendingApproval() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: try Self.macs(["studio"]))
    let held = HeldTailnet([answer])
    let (service, _, _, states) = try make(tailnet: held.tailnet)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = Self.enter(viewer, knowsMac: false)
    _ = try await waitForRequest(states)
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await settle()
    close()
    await served
    do {
      _ = try await entered
      Issue.record("let in while waiting for Allow")
    } catch {
      // A routes or tailnet Macs message the pairing reader took would end it as garbled, never as closed.
      #expect(error as? LinkError == .closed)
    }
    let heard = await Self.rest(of: viewer)
    #expect(!heard.contains(where: Self.isMacs))
    #expect(!heard.contains(.routes(Routes(firstOf: answer.routes))))
  }

  @Test("a session that ends while it waits out an older ask of Tailscale asks nothing more once that ask ends")
  func cancelledAsksNothing() async throws {
    let answer = TailnetAnswer(routes: [try Self.route()], macs: [])
    let held = HeldTailnet([answer], heldFrom: 1)
    let (service, store, _, _) = try make(tailnet: held.tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let firstServed: Void = service.serve(first.host)
    _ = try await Self.enter(first.viewer)
    await eventually { held.asked == 1 }
    await service.endSession()
    first.close()
    await firstServed
    // Let in while the first session's ask is still under way, so it waits that ask out for one of its own.
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await settle()
    await service.endSession()
    close()
    await served
    held.letGo()
    await settle()
    #expect(held.asked == 1)
  }
}
