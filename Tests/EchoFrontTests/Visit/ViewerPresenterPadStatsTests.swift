import EchoModel
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct ViewerPresenterPadStatsTests {
  private static let summary = StatsSummary(
    framesPerSecond: 60,
    glass: .microseconds(18_400),
    glassSlowest: .milliseconds(31),
    late: 0,
    encode: .milliseconds(6),
    network: .milliseconds(5),
    decode: .milliseconds(2),
    present: .milliseconds(8),
    bytesPerSecond: 6_200_000,
    qp: 22
  )

  private static func watching(_ summary: StatsSummary?) -> Watching {
    var watching = Watching.sample()
    watching.stats = summary
    watching.roundTrip = summary == nil ? nil : .milliseconds(4)
    return watching
  }

  @Test("the numbers to glance at are the delay, the frames and the data, each apart from its unit")
  func glances() throws {
    let stats = try #require(ViewerPresenter.padStats(Self.watching(Self.summary), device: [], here: .iPhone))
    #expect(
      stats.glances == [
        .init(label: "Delay", value: "18", unit: "ms"),
        .init(label: "Frames", value: "60", unit: "a second"),
        .init(label: "Data", value: "6.2", unit: "MB/s"),
      ]
    )
  }

  @Test("the slowest twentieth's delay has a line of its own, over how the picture comes, beside where its time goes")
  func columns() throws {
    let stats = try #require(ViewerPresenter.padStats(Self.watching(Self.summary), device: [], here: .iPad))
    #expect(stats.picture.first == StatsLine(label: "Slowest", value: "31 ms"))
    #expect(stats.picture.last == StatsLine(label: "Quality", value: "Sharp"))
    #expect(stats.time.map(\.label) == ["Round trip", "Encode", "Network", "Decode", "Draw"])
    #expect(stats.time.map(\.value) == ["4 ms", "6 ms", "5 ms", "2 ms", "8 ms"])
    #expect(stats.wide.isEmpty)
  }

  @Test("before anything is measured each number is a dash with no unit")
  func unmeasured() throws {
    let stats = try #require(ViewerPresenter.padStats(Self.watching(nil), device: [], here: .iPhone))
    #expect(stats.glances.allSatisfy { $0.value == ViewerWords.none && $0.unit.isEmpty })
    let lines = stats.picture + stats.time
    #expect(lines.allSatisfy { $0.value == ViewerWords.none })
  }

  @Test("a still screen's data is a number, not a word")
  func still() {
    let rate = DataRate(bytesPerSecond: 0)
    #expect(rate.count == "0")
    #expect(rate.unit.hasSuffix("/s"))
  }

  @Test("the visit's data ends the picture's column; why the device saves goes across, and nowhere while it doesn't")
  func deviceLines() throws {
    let used = StatsLine(label: ViewerWords.thisVisit, value: "38 MB")
    let saving = StatsLine(label: ViewerWords.saving, value: "Low Power Mode is on")
    let watching = Self.watching(Self.summary)
    let saves = try #require(ViewerPresenter.padStats(watching, device: [saving, used], here: .iPhone))
    #expect(saves.picture.last == used)
    #expect(saves.wide == [saving])
    let nothing = StatsLine(label: ViewerWords.saving, value: ViewerWords.none)
    let not = try #require(ViewerPresenter.padStats(watching, device: [nothing, used], here: .iPhone))
    #expect(not.wide.isEmpty)
  }

  @Test("the pad's stats come with the stats shown, and never on a Mac")
  func whereShown() {
    for (here, shows, has) in [(Here.iPhone, true, true), (.iPhone, false, false), (.mac, true, false)] {
      var facts = ChromeFacts.sample(.connected(Self.watching(Self.summary)), here: here)
      facts.showsStats = shows
      let stats = ViewerPresenter.chrome(facts).padStats
      #expect((stats != nil) == has)
    }
  }
}
