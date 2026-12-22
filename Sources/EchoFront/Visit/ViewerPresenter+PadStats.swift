import EchoModel
import EchoViewer
import Foundation

/// The stats on the pad under an iOS picture.
extension ViewerPresenter {
  /// The stats the pad shows: how long a picture takes, how often one comes and how much data they take, to glance at;
  /// then how the picture comes out and where its time goes, side by side; and across the card, what is too long for a
  /// column, as why the device saves, left out while it saves nothing.
  ///
  /// - Parameters:
  ///   - watching: What the session shows.
  ///   - device: The device's own lines (``deviceLines(_:)``).
  ///   - here: The device.
  /// - Returns: The stats; nil on a Mac, whose window has no pad.
  static func padStats(_ watching: Watching, device: [StatsLine], here: Here) -> PadStatsState? {
    switch here {
    case .mac: nil
    case .iPad, .iPhone:
      padStats(watching, device: device)
    }
  }

  private static func padStats(_ watching: Watching, device: [StatsLine]) -> PadStatsState {
    let used = device.filter { $0.label == ViewerWords.thisVisit }
    let saving = device.filter { $0.label != ViewerWords.thisVisit && $0.value != ViewerWords.none }
    return PadStatsState(
      glances: glances(watching.stats),
      picture: pictureLines(watching) + used,
      time: timeLines(watching),
      wide: soundLines(watching) + saving
    )
  }

  private static func glances(_ summary: StatsSummary?) -> [PadStatsState.Glance] {
    let data = summary.map { DataRate(bytesPerSecond: $0.bytesPerSecond) }
    return [
      glance(ViewerWords.delay, summary?.glass.map(count), ViewerWords.milliseconds),
      glance(ViewerWords.frames, summary.map { $0.framesPerSecond.formatted() }, ViewerWords.framesUnit),
      glance(ViewerWords.data, data?.count, data?.unit ?? ""),
    ]
  }

  private static func glance(_ label: String, _ value: String?, _ unit: String) -> PadStatsState.Glance {
    PadStatsState.Glance(label: label, value: value ?? ViewerWords.none, unit: value == nil ? "" : unit)
  }

  private static func pictureLines(_ watching: Watching) -> [StatsLine] {
    let summary = watching.stats
    return [
      StatsLine(label: ViewerWords.slowest, value: spaced(summary?.glassSlowest)),
      StatsLine(label: ViewerWords.late, value: summary.map { ViewerWords.lateFrames($0.late) } ?? ViewerWords.none),
      StatsLine(
        label: ViewerWords.picture,
        value: watching.stream.map { ViewerWords.size($0.width, $0.height) } ?? ViewerWords.none
      ),
      StatsLine(label: ViewerWords.quality, value: summary.map { ViewerWords.sharpness($0.qp) } ?? ViewerWords.none),
    ]
  }

  private static func timeLines(_ watching: Watching) -> [StatsLine] {
    let summary = watching.stats
    return [
      StatsLine(label: ViewerWords.roundTrip, value: spaced(watching.roundTrip)),
      StatsLine(label: ViewerWords.encode, value: spaced(summary?.encode)),
      StatsLine(label: ViewerWords.network, value: spaced(summary?.network)),
      StatsLine(label: ViewerWords.decode, value: spaced(summary?.decode)),
      StatsLine(label: ViewerWords.draw, value: spaced(summary?.present)),
    ]
  }

  private static func count(_ duration: Duration) -> String {
    let milliseconds = duration / .milliseconds(1)
    return Int(milliseconds.rounded())
      .formatted()
  }

  // Milliseconds with their unit after a space, as the numbers over them stand: "31 ms".
  private static func spaced(_ duration: Duration?) -> String {
    duration?.formatted(.units(allowed: [.milliseconds], width: .abbreviated, fractionalPart: .hide))
      ?? ViewerWords.none
  }
}
