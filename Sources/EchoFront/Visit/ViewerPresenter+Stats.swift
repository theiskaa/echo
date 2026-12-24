import EchoModel
import EchoViewer
import Foundation

/// The stats card's lines.
extension ViewerPresenter {
  /// The stats card: how long a picture takes from screen to screen (the median, and the slowest twentieth), how
  /// often and how large it comes, the round trip, where the time goes, how sharp it is, and how many are late; and
  /// last, the device's own, such as why it saves and the data the visit has used.
  static func stats(_ watching: Watching, device: [StatsLine] = []) -> [StatsLine] {
    let summary = watching.stats
    let lines = [
      StatsLine(label: ViewerWords.delay, value: delay(summary)),
      StatsLine(label: ViewerWords.frames, value: summary.map { ViewerWords.perSecond($0.framesPerSecond) } ?? none),
      StatsLine(
        label: ViewerWords.picture,
        value: watching.stream.map { ViewerWords.size($0.width, $0.height) } ?? none
      ),
      StatsLine(label: ViewerWords.data, value: summary.map { bytes($0.bytesPerSecond) } ?? none),
      StatsLine(label: ViewerWords.roundTrip, value: milliseconds(watching.roundTrip)),
      StatsLine(label: ViewerWords.encode, value: milliseconds(summary?.encode)),
      StatsLine(label: ViewerWords.network, value: milliseconds(summary?.network)),
      StatsLine(label: ViewerWords.decode, value: milliseconds(summary?.decode)),
      StatsLine(label: ViewerWords.draw, value: milliseconds(summary?.present)),
      StatsLine(label: ViewerWords.quality, value: summary.map { ViewerWords.qp($0.qp) } ?? none),
      StatsLine(label: ViewerWords.late, value: summary.map { ViewerWords.lateFrames($0.late) } ?? none),
    ]
    return lines + soundLines(watching) + device
  }

  // The sound playing's line: about the data an hour of it takes; and a debug build's, how much waits of what it aims
  // at and what it did to keep going.
  static func soundLines(_ watching: Watching) -> [StatsLine] {
    guard watching.sound == .on, let profile = watching.soundProfile else {
      return []
    }
    let hour = ViewerWords.soundPerHour(size(SoundRoute.bytesPerHour(profile)))
    let data = StatsLine(label: ViewerWords.sound, value: hour)
    #if DEBUG
      guard let counts = watching.soundCounts else {
        return [data]
      }
      return [data, StatsLine(label: ViewerWords.soundQueue, value: ViewerWords.soundCounts(counts))]
    #else
      return [data]
    #endif
  }

  /// The device's own lines: why it saves, where it saves, and the data the visit has used both ways, where there is a
  /// reader of it, read only now.
  static func deviceLines(_ facts: ChromeFacts) -> [StatsLine] {
    let saving = facts.saving.map { savingLine($0, here: facts.here) }
    let traffic = facts.carried.map { read in
      let carried = read()
      return StatsLine(label: ViewerWords.thisVisit, value: size(carried.sentBytes + carried.receivedBytes))
    }
    return [saving, traffic].compactMap { $0 }
  }

  private static func delay(_ summary: StatsSummary?) -> String {
    guard let median = summary?.glass, let slowest = summary?.glassSlowest else {
      return none
    }
    return ViewerWords.delay(milliseconds(median), slowest: milliseconds(slowest))
  }

  private static let none = ViewerWords.none

  // Milliseconds with their unit after a space, as the other lines have theirs: "31 ms".
  static func milliseconds(_ duration: Duration?) -> String {
    duration?.formatted(.units(allowed: [.milliseconds], width: .abbreviated, fractionalPart: .hide)) ?? none
  }

  private static func bytes(_ count: Int) -> String {
    ViewerWords.bytes(size(count))
  }

  // A count of bytes as a person reads it, such as 38 MB.
  private static func size(_ count: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .decimal)
  }
}
