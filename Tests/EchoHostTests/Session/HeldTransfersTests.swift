import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HeldTransfersTests {
  private static let viewer = KeyHash.sample("viewer")
  private static let other = KeyHash.sample("other")

  private static func offer(_ name: String = "a") throws -> FileOffer {
    try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: name))
  }

  // Holds `held` for the viewer as a transfer cut short.
  private static func hold(_ held: String, in keeper: HeldTransfers<String>, offer: FileOffer) async {
    let ticket = await keeper.begin(viewer)
    await keeper.end(ticket, keeping: (held, offer))
  }

  @Test("a held transfer is given only to the same Mac and the same offer, and once")
  func sameMacAndOffer() async throws {
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { discarded.record($0) })
    await Self.hold("cut", in: keeper, offer: try Self.offer())
    #expect(await keeper.take(Self.other, offer: try Self.offer()).taken == nil)
    #expect(await keeper.take(Self.viewer, offer: try Self.offer("b")).taken == nil)
    let taken = try #require(await keeper.take(Self.viewer, offer: try Self.offer()).taken)
    #expect(taken.held == "cut")
    await keeper.end(taken.ticket, keeping: nil)
    #expect(await keeper.take(Self.viewer, offer: try Self.offer()).taken == nil)
    #expect(discarded.all.isEmpty)
  }

  @Test("a keeper is empty only while nothing is under way or held")
  func empty() async throws {
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { _ in })
    #expect(await keeper.isEmpty)
    let ticket = await keeper.begin(Self.viewer)
    #expect(await !keeper.isEmpty)
    await keeper.end(ticket, keeping: ("cut", try Self.offer()))
    #expect(await !keeper.isEmpty)
    await keeper.drop(Self.viewer)
    #expect(await keeper.isEmpty)
  }

  @Test("a held transfer is thrown away once its time is up")
  func expires() async throws {
    let clock = ManualClock()
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: { try await clock.sleep(for: $0) }, discard: { discarded.record($0) })
    await Self.hold("cut", in: keeper, offer: try Self.offer())
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HeldTransfers<String>.holds - .seconds(1))
    #expect(clock.sleeping == 1 && discarded.all.isEmpty)
    clock.advance(by: .seconds(1))
    await eventually { discarded.all == ["cut"] }
    #expect(await keeper.take(Self.viewer, offer: try Self.offer()).taken == nil)
  }

  @Test("a transfer that begins that way drops the one held")
  func newerDrops() async throws {
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { discarded.record($0) })
    await Self.hold("first", in: keeper, offer: try Self.offer())
    _ = await keeper.begin(Self.viewer)
    #expect(discarded.all == ["first"])
  }

  @Test("a transfer that may no longer start as it begins drops nothing held, and gets no ticket")
  func beginRefused() async throws {
    let discarded = Recorder<String>()
    // A take waits for nothing under way, so one begun by mistake is found at once.
    let keeper = HeldTransfers<String>(
      pause: { duration in
        if duration != HeldTransfers<String>.settling {
          try await ManualClock.never(duration)
        }
      },
      discard: { discarded.record($0) }
    )
    await Self.hold("first", in: keeper, offer: try Self.offer())
    #expect(await keeper.begin(Self.viewer, while: { false }) == nil)
    #expect(discarded.all.isEmpty)
    #expect(await keeper.take(Self.viewer, offer: try Self.offer()).taken?.held == "first")
  }

  @Test("a hand-over older than a transfer begun since is thrown away")
  func lateHandOver() async throws {
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { discarded.record($0) })
    let late = await keeper.begin(Self.viewer)
    _ = await keeper.begin(Self.viewer)
    await keeper.end(late, keeping: ("late", try Self.offer()))
    #expect(discarded.all == ["late"])
  }

  @Test("a resume waits for the transfer still under way to be handed over")
  func waitsForHandOver() async throws {
    let (waits, wait) = AsyncStream<Void>.makeStream()
    let keeper = HeldTransfers<String>(
      pause: { duration in
        if duration == HeldTransfers<String>.settling {
          wait.yield()
        }
        try await ManualClock.never(duration)
      },
      discard: { _ in }
    )
    let ticket = await keeper.begin(Self.viewer)
    let offer = try Self.offer()
    async let taken = keeper.take(Self.viewer, offer: offer)
    for await _ in waits {
      break
    }
    await keeper.end(ticket, keeping: ("cut", offer))
    #expect(await taken.taken?.held == "cut")
  }

  @Test("a resume whose session may no longer take it up as the hand-over comes leaves it held for the next")
  func waitingResumeOfAnEndedSession() async throws {
    let (waits, wait) = AsyncStream<Void>.makeStream()
    let keeper = HeldTransfers<String>(
      pause: { duration in
        if duration == HeldTransfers<String>.settling {
          wait.yield()
        }
        try await ManualClock.never(duration)
      },
      discard: { _ in }
    )
    let takes = Mutex(true)
    let ticket = await keeper.begin(Self.viewer)
    let offer = try Self.offer()
    async let replaced = keeper.take(Self.viewer, offer: offer) { takes.withLock { $0 } }
    for await _ in waits {
      break
    }
    takes.withLock { $0 = false }
    await keeper.end(ticket, keeping: ("cut", offer))
    #expect(await replaced.taken == nil)
    #expect(await keeper.take(Self.viewer, offer: offer).taken?.held == "cut")
  }

  @Test("a resume waits past a slow stop for a hand-over still under way, rather than find nothing while it may come")
  func waitsForASlowHandOver() async throws {
    let clock = ManualClock()
    let keeper = HeldTransfers<String>(pause: { try await clock.sleep(for: $0) }, discard: { _ in })
    let ticket = await keeper.begin(Self.viewer)
    let offer = try Self.offer()
    async let taken = keeper.take(Self.viewer, offer: offer)
    await eventually { clock.sleeping == 1 }
    // Longer than a session takes to stop, as a drop slow to be placed: the resume still waits.
    clock.advance(by: .seconds(30))
    #expect(clock.sleeping == 1)
    await keeper.end(ticket, keeping: ("cut", offer))
    #expect(await taken.taken?.held == "cut")
  }

  @Test("a resume waits for the hand-over no longer than it is given, then leaves it as it is, never called gone")
  func waitsNoLonger() async throws {
    let clock = ManualClock()
    let keeper = HeldTransfers<String>(pause: { try await clock.sleep(for: $0) }, discard: { _ in })
    _ = await keeper.begin(Self.viewer)
    let offer = try Self.offer()
    async let taken = keeper.take(Self.viewer, offer: offer)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HeldTransfers<String>.settling)
    let found = await taken
    #expect(found.taken == nil)
    #expect(!found.isGone)
  }

  @Test("a resume for nothing held and nothing under way finds it gone at once")
  func nothingHeldIsGone() async throws {
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { _ in })
    #expect(await keeper.take(Self.viewer, offer: try Self.offer()).isGone)
  }

  @Test("a resume whose wait is given up stops waiting at once, takes nothing, and calls nothing gone")
  func givenUpWait() async throws {
    let clock = ManualClock()
    let keeper = HeldTransfers<String>(pause: { try await clock.sleep(for: $0) }, discard: { _ in })
    let ticket = await keeper.begin(Self.viewer)
    let offer = try Self.offer()
    let waiting = Task { await keeper.take(Self.viewer, offer: offer) }
    await eventually { clock.sleeping == 1 }
    waiting.cancel()
    let found = await waiting.value
    #expect(found.taken == nil)
    #expect(!found.isGone)
    await eventually { clock.sleeping == 0 }
    // What the transfer under way hands over stays for the next resume.
    await keeper.end(ticket, keeping: ("cut", offer))
    #expect(await keeper.take(Self.viewer, offer: offer).taken?.held == "cut")
  }

  @Test("Stop drops what that Mac left, and what its ended session hands over after")
  func stopped() async throws {
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { discarded.record($0) })
    await Self.hold("kept", in: keeper, offer: try Self.offer())
    let ticket = await keeper.begin(Self.viewer)
    #expect(discarded.all == ["kept"])
    await keeper.drop(Self.viewer)
    await keeper.end(ticket, keeping: ("after", try Self.offer()))
    #expect(discarded.all == ["kept", "after"])
  }

  @Test("once sharing stops, what was held is thrown away and nothing more is held")
  func closed() async throws {
    let discarded = Recorder<String>()
    let keeper = HeldTransfers<String>(pause: ManualClock.never, discard: { discarded.record($0) })
    await Self.hold("held", in: keeper, offer: try Self.offer())
    await keeper.close()
    await Self.hold("after", in: keeper, offer: try Self.offer())
    #expect(discarded.all == ["held", "after"])
  }
}
