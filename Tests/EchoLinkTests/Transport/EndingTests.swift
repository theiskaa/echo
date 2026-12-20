import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

struct EndingTests {
  private let viewerKey = KeyHash.sample("viewer")
  private let hostKey = KeyHash.sample("host")

  @Test("a link whose session the other Mac ended is kept as it goes, its pings stopped; one ended here goes as usual")
  func keptWhenEndedThere() {
    let quieted = Mutex(0)
    let (viewer, _, _) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let keeping = KeptParts(most: .max, forGood: true)
    #expect(!viewer.letGo(endedHere: true, to: keeping))
    #expect(quieted.withLock { $0 } == 0)
    #expect(viewer.letGo(endedHere: false, to: keeping))
    #expect(quieted.withLock { $0 } == 1)
    #expect(keeping.count == 1)
  }

  @Test("where nothing is kept, a link whose session the other Mac ended goes as it is let go, its pings stopped")
  func letGoWhereNothingKept() {
    let quieted = Mutex(0)
    let (viewer, _, _) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let letGo = KeptParts(most: .max, forGood: false)
    #expect(!viewer.letGo(endedHere: false, to: letGo))
    #expect(quieted.withLock { $0 } == 1)
    #expect(letGo.count == 0)
  }

  @Test("a link let go with no keeping named keeps by this Mac's own rule, and never one ended here")
  func ownRuleUnlessNamed() {
    let (viewer, _, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    #expect(!viewer.letGo(endedHere: true))
    #expect(viewer.letGo(endedHere: false) == EndedConnections.forGood)
  }

  @Test("a link this Mac ended ends for the other Mac as it is let go, though nothing reads it; one kept goes on")
  func endedHereEndsAtOnce() {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    #expect(!viewer.letGo(endedHere: false, to: KeptParts(most: .max, forGood: false)))
    #expect(!host.hasEnded)
    viewer.letGo(endedHere: true)
    #expect(host.hasEnded)
  }

  // A stream in memory that says when it goes.
  private final class Piece: Sendable {
    private let gone: Told<Int>

    init(_ gone: Told<Int>) {
      self.gone = gone
    }

    deinit {
      gone.record(1)
    }
  }

  // A link over lanes in memory, kept by `kept`, opening side streams by `opening` and taking them from `arrivals`.
  private func link(
    keptBy kept: KeptParts,
    opening: @escaping @Sendable (KeptParts) async throws(LinkError) -> SideStream<FileMessage> = { _ in
      throw .closed
    },
    arrivals: SideArrivals = SideArrivals()
  ) -> Link {
    let (control, _, _) = LaneStream<ControlMessage>.memoryPair()
    let (input, _, _) = LaneStream<InputMessage>.memoryPair()
    let (video, _, _) = LaneStream<Frame>.memoryPair()
    return Link(
      local: viewerKey,
      peer: hostKey,
      control: control,
      input: input,
      video: video,
      ending: Ending(),
      opening: opening,
      arrivals: arrivals,
      kept: kept
    )
  }

  // A link that opens its side streams as a dialled one does, each a piece in memory, told to `gone` as it goes, that
  // is never up as it is settled.
  private func dialled(
    keptBy kept: KeptParts,
    gone: Told<Int>,
    arrivals: SideArrivals = SideArrivals()
  ) -> Link {
    let opening = LinkDialer.sides(
      pause: ManualClock.never,
      open: { Piece(gone) },
      alive: { _ in false },
      start: { hold throws(LinkError) in Self.side(on: hold) }
    )
    return link(keptBy: kept, opening: opening, arrivals: arrivals)
  }

  // A side stream on `hold` that carries nothing, and lets the hold go as it ends.
  private static func side<Stream>(on hold: SideHold<Stream>) -> SideStream<FileMessage> {
    SideStream(
      send: { _ in },
      receive: { _ in nil },
      finish: {},
      end: { hold.release() }
    )
  }

  @Test(
    "a dialled link, and a side stream it opened that ended cut off, go to the keeping it was made with, by its rule",
    arguments: [true, false]
  )
  func dialledKeptByItsOwn(forGood: Bool) async throws {
    let keeping = KeptParts(most: .max, forGood: forGood)
    let gone = Told<Int>()
    let link = dialled(keptBy: keeping, gone: gone)
    let side = try await link.openFileStream()
    await side.end()
    #expect(keeping.count == (forGood ? 1 : 0))
    #expect(gone.all.count == (forGood ? 0 : 1))
    #expect(link.letGo(endedHere: false) == forGood)
    #expect(keeping.count == (forGood ? 2 : 0))
  }

  @Test(
    "a taken link, and a side stream that arrived on it, go to the keeping its arrivals were made with, by its rule",
    arguments: [true, false]
  )
  func takenKeptByItsOwn(forGood: Bool) async throws {
    let keeping = KeptParts(most: .max, forGood: forGood)
    let gone = Told<Int>()
    let arrivals = SideArrivals(keptBy: keeping) { _ in }
    let link = link(keptBy: keeping, arrivals: arrivals)
    var taking = link.fileStreams()
      .makeAsyncIterator()
    let reading = SideReading<Piece>(unread: { _ in }, leftover: { _ in })
    async let arrived: Void = arrivals.arrived(Piece(gone), reading: reading) { hold in Self.side(on: hold) }
    let side = try #require(await taking.next())
    await side.end()
    await arrived
    #expect(keeping.count == (forGood ? 1 : 0))
    #expect(gone.all.count == (forGood ? 0 : 1))
    #expect(link.letGo(endedHere: false) == forGood)
    #expect(keeping.count == (forGood ? 2 : 0))
  }

  @Test("a keeping that kept a link and its side streams holds nothing of itself, so it goes once nothing holds it")
  func keepingGoes() async throws {
    weak var gone: KeptParts?
    do {
      let keeping = KeptParts(most: .max, forGood: true)
      gone = keeping
      let arrivals = SideArrivals(keptBy: keeping) { _ in }
      let link = dialled(keptBy: keeping, gone: Told<Int>(), arrivals: arrivals)
      let side = try await link.openFileStream()
      await side.end()
      #expect(link.letGo(endedHere: false))
      #expect(keeping.count == 2)
    }
    #expect(gone == nil)
  }
}
