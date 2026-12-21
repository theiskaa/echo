import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

extension RecordedFront {
  static let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)

  static func studioPair() -> (Link, Link, @Sendable () -> Void) {
    Link.memoryPair(viewer: KeyHash.sample("Home"), host: studio.key)
  }

  static func studioPairs(then key: KeyHash? = nil) -> ((Link, Link), (Link, Link), () -> Void) {
    let (first, mac, closeFirst) = studioPair()
    let (second, next, closeSecond) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: key ?? studio.key)
    return (
      (first, mac), (second, next),
      {
        closeFirst()
        closeSecond()
      }
    )
  }

  // A dial nobody answers, until its visit gives it up.
  static let unanswered: ViewerSession.Dial = { _, name, _, _, limit throws(LinkError) in
    try? await ManualClock.never(limit)
    throw .unreachable(name)
  }

  static func pairedOnce(over link: Link) async throws -> RecordedFront {
    let dials = Recorder<Int>()
    let dial: ViewerSession.Dial = {
      [unanswered = Self.unanswered] address, name, identity, key, limit throws(LinkError) in
      dials.record(1)
      guard dials.all.count > 1 else {
        return link
      }
      return try await unanswered(address, name, identity, key, limit)
    }
    return try await home(paired: [studio], dial: dial)
  }

  static func endedStudio(on clock: ManualClock) async throws -> (RecordedFront, Visit) {
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let front = try await home(dials: [unreachable, unreachable])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.shown?.ended == true }
    return (front, visit)
  }

  static func paired(over link: Link) async throws -> RecordedFront {
    try await home(paired: [studio], dials: [.success(link)])
  }

  func openStudio(on clock: ManualClock) -> Visit {
    let visit = Visit(front: front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: Self.studio.key)
    return visit
  }

  static func studioForFiles(_ link: Link, mac: Link, clock: ManualClock) async throws -> (RecordedFront, Visit) {
    let front = try await paired(over: link)
    front.arrives = true
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    return (front, visit)
  }

  static func studioOpen(
    _ mac: Link,
    clock: ManualClock,
    dials: [Result<Link, LinkError>],
    drawsPointer: Bool = false,
    placesGenerations: Bool = false
  ) async throws -> (RecordedFront, Visit) {
    let front = try await home(paired: [studio], dials: dials)
    front.drawsPointer = drawsPointer
    front.placesGenerations = placesGenerations
    let visit = front.openStudio(on: clock)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    return (front, visit)
  }

  /// A front end for Home, paired with `paired`, whose dials find `dials` in turn.
  ///
  /// - Parameters:
  ///   - paired: The Macs Home is paired with.
  ///   - dials: What each dial finds, in turn.
  /// - Returns: The front end.
  /// - Throws: When a Mac can't be remembered.
  static func home(paired: [PairedMac] = [], dials: [Result<Link, LinkError>]) async throws -> RecordedFront {
    let (identity, store) = try await identityAndStore(paired: paired)
    return RecordedFront(identity: identity, store: store, dials: dials)
  }

  /// A front end for Home, paired with `paired`, whose dials go as `dial` says.
  ///
  /// - Parameters:
  ///   - paired: The Macs Home is paired with.
  ///   - dial: How each dial goes.
  /// - Returns: The front end.
  /// - Throws: When a Mac can't be remembered.
  static func home(paired: [PairedMac] = [], dial: @escaping ViewerSession.Dial) async throws -> RecordedFront {
    let (identity, store) = try await identityAndStore(paired: paired)
    return RecordedFront(identity: identity, store: store, dial: dial)
  }

  static func identityAndStore(paired: [PairedMac]) async throws -> (Identity, PairedMacsStore) {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    return (identity, store)
  }
}
