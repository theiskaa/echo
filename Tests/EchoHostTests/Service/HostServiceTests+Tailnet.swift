import EchoLink
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  private static func answer() throws -> TailnetAnswer {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let address = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 2]))
    let studio = try #require(TailnetMac(name: "studio", route: address))
    return TailnetAnswer(routes: [route], macs: [studio])
  }

  // The control messages the viewer hears until the shared Mac answers a clock probe sent once `ready` holds, or at
  // once when it holds for nothing yet heard.
  private static func heard(on viewer: Link, until ready: (ControlMessage?) -> Bool) async throws -> [ControlMessage] {
    var heard: [ControlMessage] = []
    var probed = ready(nil)
    if probed {
      try await viewer.control.send(.clockProbe(ClockProbe(id: 77, sent: 1)))
    }
    while true {
      let message = try await viewer.control.receive()
      if case .clockReply(let reply) = message, reply.id == 77 {
        return heard
      }
      heard.append(message)
      if !probed, ready(message) {
        probed = true
        try await viewer.control.send(.clockProbe(ClockProbe(id: 77, sent: 1)))
      }
    }
  }

  @Test("a viewer that asks hears the tailnet's Macs once, however often it asks")
  func asksHearsOnce() async throws {
    let answer = try Self.answer()
    let (service, store, _, _) = try make(tailnet: Tailnet(macs: { [] }, answer: { answer }))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    var heard = try await Self.heard(on: viewer, until: Self.isTailnetMacs)
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    heard += try await Self.heard(on: viewer) { _ in true }
    heard += try await Self.heard(on: viewer) { _ in true }
    #expect(heard.filter(Self.isTailnetMacs) == [.tailnetMacs(TailnetMacs(firstOf: answer.macs))])
    close()
    await served
  }

  private static func isTailnetMacs(_ message: ControlMessage?) -> Bool {
    if case .tailnetMacs = message {
      return true
    }
    return false
  }

  @Test("a viewer that doesn't ask hears none of the tailnet's Macs, only this Mac's routes")
  func silentHearsNone() async throws {
    let answer = try Self.answer()
    let (service, store, _, _) = try make(tailnet: Tailnet(macs: { [] }, answer: { answer }))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    let heard = try await Self.heard(on: viewer) { message in
      if case .routes = message {
        return true
      }
      return false
    }
    #expect(heard.contains(.routes(Routes(firstOf: answer.routes))))
    #expect(!heard.contains(where: Self.isTailnetMacs))
    close()
    await served
  }

  @Test("nothing of the tailnet is sent before a device is let in, as a probe or an unpaired one asking, cache warm")
  func nothingBeforeLetIn() async throws {
    let answer = try Self.answer()
    let (service, store, _, _) = try make(tailnet: Tailnet(macs: { [] }, answer: { answer }))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    // A paired Mac's session first, so Tailscale's answer is kept and nothing would need asking.
    let paired = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let pairedServed: Void = service.serve(paired.host)
    _ = try await Self.enter(paired.viewer)
    _ = try await Self.heard(on: paired.viewer) { $0 == .routes(Routes(firstOf: answer.routes)) }
    paired.close()
    await pairedServed
    let stranger = KeyHash.sample("stranger")
    let probe = Link.memoryPair(viewer: stranger, host: hostKey)
    async let probeServed: Void = service.serve(probe.host)
    try await probe.viewer.control.send(.tailnetWanted(TailnetWanted()))
    let (viewer, host, close) = Link.memoryPair(viewer: stranger, host: hostKey)
    async let served: Void = service.serve(host)
    try await viewer.control.send(.hello(Hello(name: "Stranger")))
    let welcome = try await viewer.control.receive()
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await settle()
    probe.close()
    close()
    await probeServed
    await served
    #expect(welcome == .welcome(Welcome(name: "work", paired: false)))
    // Everything either was sent, read to the end once nothing is left to send it.
    for link in [probe.viewer, viewer] {
      var heard: [ControlMessage] = []
      while let message = try? await link.control.receive() {
        heard.append(message)
      }
      #expect(!heard.contains(where: Self.isTailnetMacs))
      #expect(!heard.contains(.routes(Routes(firstOf: answer.routes))))
    }
  }

  @Test("one Tailscale ask serves both this Mac's routes and its tailnet's Macs")
  func oneAsk() async throws {
    let answer = try Self.answer()
    let asked = Mutex(0)
    let listed = Mutex(0)
    let tailnet = Tailnet {
      listed.withLock { $0 += 1 }
      return []
    } answer: {
      asked.withLock { $0 += 1 }
      return answer
    }
    let (service, store, _, _) = try make(tailnet: tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    let heard = try await Self.heard(on: viewer, until: Self.isTailnetMacs)
    #expect(heard.contains(.routes(Routes(firstOf: answer.routes))))
    #expect(heard.contains(.tailnetMacs(TailnetMacs(firstOf: answer.macs))))
    #expect(asked.withLock { $0 } == 1)
    #expect(listed.withLock { $0 } == 0)
    close()
    await served
  }
}
