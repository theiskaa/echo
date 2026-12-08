import CryptoKit
import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Security
import Testing

@testable import EchoMobile

@MainActor
struct MobileVisitTests {
  private let viewerKey = KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8))))
  private let hostKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))

  @Test("They Don't Match cancels the dial before it answers no")
  func codesDifferCancels() async throws {
    let quiets = Recorder<Int>()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey, quiet: { quiets.record(1) })
    defer { close() }
    let visit = try makeVisit { _, _, _, _, _ in viewer }
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try await pair(on: host)
    await eventually { visit.shown?.chrome.message?.action?.event == .codesMatch }
    visit.send(.codesDiffer)
    await #expect(throws: LinkError.self) {
      try await host.control.receive()
    }
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(quiets.all.isEmpty)
    #expect(visit.shown?.ended == true)
  }

  @Test("a visit left behind is answered no")
  func leftBehindAnsweredNo() async throws {
    let (first, _, closeFirst) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (second, host, closeSecond) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let visit = try makeVisit { address, _, _, _, _ in address == "Studio.local" ? first : second }
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    visit.connect(to: "Work.local", called: "Work", expecting: nil)
    try await pair(on: host)
    await eventually { visit.shown?.chrome.message?.action?.event == .codesMatch }
    async let leftBehind = visit.confirm(1)
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(visit.shown?.chrome.message?.action?.event == .codesMatch)
    visit.send(.codesMatch)
    #expect(await leftBehind == false)
    #expect(visit.shown?.chrome.message?.action?.event != .codesMatch)
  }

  // The Mac's side of pairing, by hand, up to the code both people compare.
  private func pair(on host: Link) async throws {
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairCommit = try await host.control.receive() else {
      Issue.record("no commitment came")
      return
    }
    try await host.control.send(.pairValue(PairValue(value: PairingBytes(InlineArray(repeating: 7)))))
    guard case .pairReveal = try await host.control.receive() else {
      Issue.record("no reveal came")
      return
    }
  }

  private func makeVisit(dial: @escaping ViewerSession.Dial) throws -> MobileVisit {
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    let identity = try #require(Identity(privateKey: key, name: "iPad", counter: .unsaved()))
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    return MobileVisit(
      device: MobileContainer(identity: identity, store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal)),
      preferences: MobilePreferences(defaults),
      dial: dial
    ) {}
  }
}
