import EchoModel
import Foundation

/// The stats card with made-up measures, for where Settings shows what the stats are.
extension ViewerPresenter {
  private static let sampleDelay = Duration.milliseconds(18)
  private static let sampleSlowest = Duration.milliseconds(31)
  private static let sampleFrames = 60
  private static let sampleWidth: UInt32 = 2880
  private static let sampleHeight: UInt32 = 1800
  private static let sampleBytes = 6_200_000
  private static let sampleRoundTrip = Duration.milliseconds(4)
  private static let sampleEncode = Duration.milliseconds(6)
  private static let sampleNetwork = Duration.milliseconds(5)
  private static let sampleDecode = Duration.milliseconds(2)

  /// The card's first lines as a good link shows them, in the words and the forms of the real ones: the delay, how
  /// often and how large the picture comes, the data, the round trip, and where the time goes.
  package static let sampleStats = [
    StatsLine(
      label: ViewerWords.delay,
      value: ViewerWords.delay(milliseconds(sampleDelay), slowest: milliseconds(sampleSlowest))
    ),
    StatsLine(label: ViewerWords.frames, value: ViewerWords.perSecond(sampleFrames)),
    StatsLine(label: ViewerWords.picture, value: ViewerWords.size(sampleWidth, sampleHeight)),
    StatsLine(label: ViewerWords.data, value: bytes(sampleBytes)),
    StatsLine(label: ViewerWords.roundTrip, value: milliseconds(sampleRoundTrip)),
    StatsLine(label: ViewerWords.encode, value: milliseconds(sampleEncode)),
    StatsLine(label: ViewerWords.network, value: milliseconds(sampleNetwork)),
    StatsLine(label: ViewerWords.decode, value: milliseconds(sampleDecode)),
  ]
}
