import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// The Macs paired Macs handed over from their tailnets, as this device keeps and asks them.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerTailnetTests {
  private let suite: TestDefaults
  private let work = PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)
  private let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )

  init() throws {
    suite = try TestDefaults()
  }

  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  private func controller(
    paired: [PairedMac],
    tunnel: Bool = true,
    nearby: @escaping @Sendable () async -> [FoundMac] = { [] },
    ask: @escaping MacSearch.Ask = { _, _, _ in .noAnswer },
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ async throws(LinkError) in throw .closed }
  ) async throws -> MobileController {
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    return MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(
        nearby: Nearby(macs: nearby),
        tailnet: .kept(in: preferences),
        tunnel: { tunnel },
        ask: ask
      ),
      preferences: preferences,
      seams: .test(clock: ManualClock(), dial: dial)
    )
  }

  @Test("a forgotten Mac takes its list with it, and another Mac's stays")
  func forgottenTakesItsList() async throws {
    let kept = MobilePreferences(suite.defaults, kind: .iPhone)
    kept.tailnets.heard([try mac("isswork", 2)], from: studio.key, at: .now)
    kept.tailnets.heard([try mac("desk", 3)], from: work.key, at: .now)
    let controller = try await controller(paired: [work, studio])
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: studio.key))))
    await eventually { controller.state.home.everyMac.count == 1 }
    await eventually {
      let kept = MobilePreferences(suite.defaults, kind: .iPhone)
      let macs = kept.tailnets.macs(at: .now)
      return macs.map(\.name) == ["desk"]
    }
  }

  @Test("with no tunnel up, no tailnet address is dialed, kept or a paired Mac's, while this network's Macs still are")
  func onlyWithTunnel() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("isswork", 2)], from: work.key, at: .now)
    let atRoute = PairedMac(name: "Studio", address: "100.64.0.3", key: studio.key, mayConnectHere: false)
    let asked = Recorder<String>()
    let controller = try await controller(
      paired: [work, atRoute],
      tunnel: false,
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    controller.enter(.active)
    await eventually { asked.all.contains("Work.local") }
    await settle()
    #expect(asked.all == ["Work.local"])
    #expect(!controller.state.home.everyMac.contains { $0.name == "isswork" })
  }

  @Test("a kept tailnet Mac that answers is listed nearby, not paired, with Pair")
  func keptMacListed() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("isswork", 2)], from: work.key, at: .now)
    let isswork = KeyHash.sample("isswork")
    let controller = try await controller(
      paired: [work],
      ask: { address, _, _ in address == "100.64.0.2" ? .sharing(isswork) : .noAnswer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    let row = try #require(controller.state.home.everyMac.first { $0.name == "isswork" })
    #expect(row.line == "Not paired")
  }

  @Test("a paired Mac at an address only kept on a list that doesn't answer reads Can't reach, never Not sharing")
  func keptNeverClaimsOnline() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("studio", 2)], from: work.key, at: .now)
    let atRoute = PairedMac(name: "Studio", address: "100.64.0.2", key: studio.key, mayConnectHere: false)
    let controller = try await controller(paired: [work, atRoute])
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.last?.status == MacWords.cantReach }
    #expect(controller.state.home.everyMac.map(\.status) == [MacWords.cantReach, MacWords.cantReach])
  }

  @Test("a Mac paired just now hands over its tailnet's Macs, kept and listed with Pair while the visit goes on")
  func listedDuringVisit() async throws {
    let isswork = KeyHash.sample("isswork")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await controller(
      paired: [work],
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
      ask: { [studio] address, _, _ in
        switch address {
        case "Studio.local": .sharing(studio.key)
        case "100.64.0.2": .sharing(isswork)
        default: .noAnswer
        }
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.pairByHand()
    await eventually { controller.stage?.visit.shown?.chrome.message?.action?.event == .codesMatch }
    controller.send(.main(.viewer(.codesMatch)))
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    try await host.welcomeAgain()
    // An ask that never comes holds the test until the suite's time limit cancels the read, which fails it here.
    while true {
      if case .tailnetWanted = try await host.control.receive() {
        break
      }
    }
    try await host.control.send(.routes(Routes(firstOf: [try mac("studio", 1).route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [try mac("isswork", 2)])))
    await eventually { controller.state.home.everyMac.contains { $0.name == "isswork" } }
    let row = try #require(controller.state.home.everyMac.first { $0.name == "isswork" })
    #expect(row.line == "Not paired")
    #expect(row.action == .pair(MobileWords.pair, opens: true))
    #expect(controller.stage?.visit.shown?.ended == false)
    let stored = MobilePreferences(suite.defaults, kind: .iPhone)
    let kept = stored.tailnets.macs(at: .now)
    #expect(kept.map(\.name) == ["isswork"])
  }

  @Test("a list a paired Mac hands over in place of its last takes the old one's waiting Macs off the look under way")
  func replacedListDropsWaiting() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    let numbers: ClosedRange<UInt8> = 2...7
    preferences.tailnets.heard(try numbers.map { try mac("m\($0)", $0) }, from: work.key, at: .now)
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: work.key)
    defer { close() }
    let asked = Recorder<String>()
    let released = Recorder<Bool>()
    // The held probes end however the test does, also if a step before their release throws.
    defer { released.record(true) }
    let controller = try await controller(
      paired: [work],
      ask: { [work] address, _, _ in
        asked.record(address)
        guard address != "Work.local" else {
          return .sharing(work.key)
        }
        // Unstructured: a look stopped still waits, as a handshake under way would.
        await Task {
          while released.all.isEmpty {
            await Task.yield()
          }
        }
        .value
        return .noAnswer
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { asked.all.count == 5 }
    controller.send(.main(.open(id: "Work.local")))
    try await host.welcome(as: "Work")
    try await host.welcomeAgain(as: "Work")
    // An ask that never comes holds the test until the suite's time limit cancels the read, which fails it here.
    while true {
      if case .tailnetWanted = try await host.control.receive() {
        break
      }
    }
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [])))
    await eventually {
      let stored = MobilePreferences(suite.defaults, kind: .iPhone)
      return stored.tailnets.macs(at: .now)
        .isEmpty
    }
    released.record(true)
    await eventually { asked.all.filter { $0 == "Work.local" }.count > 1 }
    await settle()
    #expect(asked.all.filter { $0.hasPrefix("100.64.0.") }.count == 4)
  }

  @Test("forgetting a Mac takes the Macs only its list had off the list at once, with no look to wait for")
  func forgottenRowsGo() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("isswork", 2)], from: studio.key, at: .now)
    let isswork = KeyHash.sample("isswork")
    let asks = Recorder<String>()
    let controller = try await controller(
      paired: [work, studio],
      ask: { address, _, _ in
        asks.record(address)
        return address == "100.64.0.2" ? .sharing(isswork) : .noAnswer
      }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 3 }
    await eventually { asks.all.count == 3 }
    await settle()
    let asked = asks.all.count
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: studio.key))))
    await eventually { controller.state.home.everyMac.map(\.name) == ["Work"] }
    #expect(asks.all.count == asked)
  }
}
