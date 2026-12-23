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

  @Test("a link this Mac is done with ends for the other Mac at once, though its lanes are still held")
  func discarded() {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    #expect(!host.hasEnded)
    viewer.discard()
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

  // A link over lanes in memory, opening side streams by `opening` and taking them from `arrivals`.
  private func link(
    opening: @escaping @Sendable () async throws(LinkError) -> SideStream<FileMessage> = { throw .closed },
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
      arrivals: arrivals
    )
  }

  // A link that opens its side streams as a dialled one does, each a piece in memory, told to `gone` as it goes.
  private func dialled(
    keptBy kept: KeptParts,
    gone: Told<Int>,
    arrivals: SideArrivals = SideArrivals()
  ) -> Link {
    let opening = LinkDialer.sides(
      keptBy: kept,
      pause: ManualClock.never,
      open: { Piece(gone) },
      start: { hold throws(LinkError) in Self.side(on: hold) }
    )
    return link(opening: opening, arrivals: arrivals)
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
    "a side stream a dialled link opens goes to the keeping its dial was given as it opens, by its rule",
    arguments: [true, false]
  )
  func dialledKeptByItsOwn(forGood: Bool) async throws {
    let keeping = KeptParts(most: .max, forGood: forGood)
    let gone = Told<Int>()
    let side = try await dialled(keptBy: keeping, gone: gone)
      .openFileStream()
    #expect(keeping.count == (forGood ? 1 : 0))
    await side.end()
    #expect(gone.all.count == (forGood ? 0 : 1))
  }

  @Test(
    "a side stream that arrives on a taken link goes to the keeping its arrivals were made with, by its rule",
    arguments: [true, false]
  )
  func takenKeptByItsOwn(forGood: Bool) async throws {
    let keeping = KeptParts(most: .max, forGood: forGood)
    let gone = Told<Int>()
    let arrivals = SideArrivals(keptBy: keeping) { _ in }
    var taking = link(arrivals: arrivals)
      .fileStreams()
      .makeAsyncIterator()
    let reading = SideReading<Piece>(unread: { _ in }, leftover: { _ in })
    async let arrived: Void = arrivals.arrived(Piece(gone), reading: reading) { hold in Self.side(on: hold) }
    let side = try #require(await taking.next())
    await side.end()
    await arrived
    #expect(keeping.count == (forGood ? 1 : 0))
    #expect(gone.all.count == (forGood ? 0 : 1))
  }

  @Test("a keeping that kept a link's side streams holds nothing of itself, so it goes once nothing holds it")
  func keepingGoes() async throws {
    weak var gone: KeptParts?
    do {
      let keeping = KeptParts(most: .max, forGood: true)
      gone = keeping
      let arrivals = SideArrivals(keptBy: keeping) { _ in }
      let link = dialled(keptBy: keeping, gone: Told<Int>(), arrivals: arrivals)
      let side = try await link.openFileStream()
      await side.end()
      #expect(keeping.count == 1)
    }
    #expect(gone == nil)
  }
}
