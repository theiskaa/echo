import CryptoKit
import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import SwiftUI
import Testing

@testable import EchoMobile

@MainActor
struct MobileControllerTests {
  private func controller(
    paired: [PairedMac] = [],
    nearby: @escaping @Sendable () async -> [FoundMac],
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed }
  ) async throws -> MobileController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    return MobileController(
      device: .success(ThisIPad(identity: identity, store: store)),
      search: MacSearch(nearby: Nearby(macs: nearby), tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in nil }),
      preferences: MobilePreferences(defaults),
      dial: dial
    )
  }

  @Test("a look runs when the scene becomes active and never while one is under way")
  func looksWhenActive() async throws {
    let (browse, ends) = AsyncStream<Void>.makeStream()
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      for await _ in browse {}
      return []
    }
    controller.enter(.active)
    await eventually { looks.all.count == 1 }
    controller.enter(.inactive)
    controller.enter(.active)
    controller.send(.main(.lookAgain))
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(looks.all.count == 1)
    ends.finish()
    await eventually { !controller.state.isLooking }
    controller.enter(.active)
    await eventually { looks.all.count == 2 }
  }

  @Test("no look runs in the background")
  func noLookInBackground() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      return []
    }
    controller.enter(.background)
    controller.enter(.inactive)
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(looks.all.isEmpty)
  }

  @Test("no look runs as the scene becomes active while a visit is under way")
  func noLookDuringVisit() async throws {
    let (viewer, host, close) = Link.memoryPair(
      viewer: KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8)))),
      host: KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    )
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        return []
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.visit?.connect(to: "Studio.local", called: "Studio", expecting: nil)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    controller.enter(.inactive)
    controller.enter(.active)
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(looks.all.isEmpty)
  }

  @Test("a look runs as a visit leaves the stage")
  func looksAsVisitLeaves() async throws {
    let (viewer, host, close) = Link.memoryPair(
      viewer: KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8)))),
      host: KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    )
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        return []
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.visit?.connect(to: "Studio.local", called: "Studio", expecting: nil)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    controller.send(.main(.viewer(.toggleStats)))
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(looks.all.isEmpty)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.visit?.shown == nil)
    await eventually { looks.all.count == 1 }
  }

  @Test("the visit ends when the scene goes to the background")
  func backgroundEndsVisit() async throws {
    let (viewer, host, close) = Link.memoryPair(
      viewer: KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8)))),
      host: KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    )
    defer { close() }
    let controller = try await controller(nearby: { [] }, dial: { _, _, _, _, _ in viewer })
    controller.visit?.connect(to: "Studio.local", called: "Studio", expecting: nil)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    controller.enter(.background)
    await #expect(throws: LinkError.self) {
      try await host.control.receive()
    }
    #expect(controller.visit?.shown == nil)
  }

  @Test("a Mac typed by an address no look saw it at has its row chosen once it lets this iPad in")
  func typedAddressChoosesItsMac() async throws {
    let studioKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    let (viewer, host, close) = Link.memoryPair(
      viewer: KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8)))),
      host: studioKey
    )
    defer { close() }
    var studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let controller = try await controller(
      paired: [studio],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.macs.count == 1 && !controller.state.isLooking }
    controller.send(.main(.select(.add)))
    controller.send(.typed("100.64.0.7"))
    controller.send(.pairTyped)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    await eventually { controller.state.selected == .mac("Studio.local") }
  }
}
