import CryptoKit
import EchoFront
import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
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
    let visit = try await makeVisit { _, _, _, _, _ in viewer }
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try await host.pairByHand()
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
    let visit = try await makeVisit { address, _, _, _, _ in address == "Studio.local" ? first : second }
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    visit.connect(to: "Work.local", called: "Work", expecting: nil)
    try await host.pairByHand()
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

  @Test("a visit opened by an address is the paired Mac's whose key let it in")
  func addressBecomesPairedMac() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false)
    let visit = try await makeVisit(paired: [studio]) { _, _, _, _, _ in viewer }
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    await eventually { visit.shown?.letIn == true }
    #expect(visit.shown?.choiceID == ListedMac.choiceID(key: hostKey))
    #expect(visit.shown?.chrome.name == "Studio")
  }

  @Test("only an address no paired Mac is known at is asked to be checked when nobody answers")
  func knownMacNeverMistyped() async throws {
    let stranger = try await makeVisit { _, _, _, _, _ throws(LinkError) in throw .unreachable("100.64.0.7") }
    stranger.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    await eventually { stranger.shown?.ended == true }
    #expect(stranger.shown?.chrome.message?.body == MobileWords.typedCantReach)
    let known = try await makeVisit { _, _, _, _, _ throws(LinkError) in throw .unreachable("Studio") }
    known.connect(to: "100.64.0.7", called: "Studio", expecting: hostKey, typed: true)
    await eventually { known.shown?.ended == true }
    #expect(known.shown?.chrome.message?.body != MobileWords.typedCantReach)
  }

  @Test("a reconnect expects the key that let this iPad in")
  func reconnectExpectsLearnedKey() async throws {
    let (first, firstHost, closeFirst) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (second, secondHost, closeSecond) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer {
      closeFirst()
      closeSecond()
    }
    // Stored at its own address with the route typed, so nothing but the visit pins its key there.
    var studio = PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false)
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let asked = Recorder<KeyHash?>()
    let visit = try await makeVisit(paired: [studio]) { _, _, _, key, _ in
      asked.record(key)
      return asked.all.count == 1 ? first : second
    }
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    guard case .hello = try await firstHost.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await firstHost.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    guard case .hello = try await secondHost.control.receive() else {
      Issue.record("no second hello came")
      return
    }
    #expect(asked.all == [nil, hostKey])
  }

  @Test("the picture's shape is the display's, kept while reconnecting and gone when the visit ends")
  func shapeFollowsDisplay() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let dials = Recorder<Int>()
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false)
    // The first dial reaches Studio. The second, as the visit reconnects, waits until the test lets it go, then finds
    // another Mac's key there, which ends the visit.
    let visit = try await makeVisit(paired: [studio]) { _, _, _, _, _ throws(LinkError) in
      dials.record(1)
      guard dials.all.count > 1 else {
        return viewer
      }
      for await _ in held {}
      throw .otherKey("Studio")
    }
    visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    #expect(visit.shape == nil)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 3456, pixelHeight: 2234, pointWidth: 1728, pointHeight: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    let shape = CGSize(width: 3456, height: 2234)
    await eventually { visit.shape == shape }
    close()
    await eventually { dials.all.count == 2 }
    #expect(visit.shown?.letIn == true)
    #expect(visit.shape == shape)
    letGo.finish()
    await eventually { visit.shown?.ended == true }
    #expect(visit.shape == nil)
  }

  private func makeVisit(paired: [PairedMac] = [], dial: @escaping ViewerSession.Dial) async throws -> MobileVisit {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    return MobileVisit(
      device: ThisIPad(identity: identity, store: store),
      preferences: MobilePreferences(defaults),
      dial: dial
    ) {}
  }
}
