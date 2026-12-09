import CryptoKit
import EchoFront
import EchoLink
import EchoTestSupport
import EchoViewer
import Foundation
import Security
import SwiftUI
import Testing

@testable import EchoMobile

@MainActor
struct MobileControllerTests {
  private func controller(
    nearby: @escaping @Sendable () async -> [FoundMac],
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed }
  ) throws -> MobileController {
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    let identity = try #require(Identity(privateKey: key, name: "iPad", counter: .unsaved()))
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    return MobileController(
      device: .success(MobileContainer(identity: identity, store: store)),
      search: MacSearch(nearby: Nearby(macs: nearby), tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in nil }),
      preferences: MobilePreferences(defaults),
      dial: dial
    )
  }

  @Test("a look runs when the scene becomes active and never while one is under way")
  func looksWhenActive() async throws {
    let (browse, ends) = AsyncStream<Void>.makeStream()
    let looks = Recorder<Int>()
    let controller = try controller {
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
    let controller = try controller {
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
    let controller = try controller(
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

  @Test("the visit ends when the scene goes to the background")
  func backgroundEndsVisit() async throws {
    let (viewer, host, close) = Link.memoryPair(
      viewer: KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8)))),
      host: KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    )
    defer { close() }
    let controller = try controller(nearby: { [] }, dial: { _, _, _, _, _ in viewer })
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
}
