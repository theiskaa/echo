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
    ask: @escaping MacSearch.Ask = { _, _, _ in .noAnswer }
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
        nearby: Nearby { [] },
        tailnet: .kept(in: preferences, tunnel: { tunnel }),
        ask: ask
      ),
      preferences: preferences,
      seams: .test(clock: ContinuousClock(), dial: { _, _, _, _, _ async throws(LinkError) in throw .closed })
    )
  }

  @Test("a forgotten Mac takes its list with it, and another Mac's stays")
  func forgottenTakesItsList() async throws {
    let kept = MobilePreferences(suite.defaults, kind: .iPhone)
    kept.tailnets.heard([try mac("isswork", 2)], from: studio.key, at: .now)
    kept.tailnets.heard([try mac("desk", 3)], from: work.key, at: .now)
    let controller = try await controller(paired: [work, studio])
    controller.enter(.active)
    await eventually { controller.state.home.macs.count == 2 }
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: studio.key))))
    await eventually { controller.state.home.macs.count == 1 }
    await eventually {
      let kept = MobilePreferences(suite.defaults, kind: .iPhone)
      return kept.tailnets.macs.map(\.name) == ["desk"]
    }
  }

  @Test("the kept list is asked only while a tunnel is up, so with Tailscale off a look waits on none of it")
  func onlyWithTunnel() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("isswork", 2)], from: work.key, at: .now)
    let off = Tailnet.kept(in: preferences, tunnel: { false })
    let on = Tailnet.kept(in: preferences, tunnel: { true })
    #expect(await off.macs() == [])
    #expect(await on.macs() == [FoundMac(name: "isswork", address: "100.64.0.2", online: true)])
  }

  @Test("a kept tailnet Mac that answers is listed as sharing over Tailscale, with Pair")
  func keptMacListed() async throws {
    let preferences = MobilePreferences(suite.defaults, kind: .iPhone)
    preferences.tailnets.heard([try mac("isswork", 2)], from: work.key, at: .now)
    let isswork = KeyHash.sample("isswork")
    let controller = try await controller(paired: [work]) { address, _, _ in
      address == "100.64.0.2" ? .sharing(isswork) : .noAnswer
    }
    controller.enter(.active)
    await eventually { controller.state.home.macs.count == 2 }
    let row = try #require(controller.state.home.macs.first { $0.name == "isswork" })
    #expect(row.line == "Sharing · Tailscale")
  }
}
