import Testing

/// A sample whose percentiles every rank rule in Echo's measurements is checked against, with what each rule takes
/// from it: the overlay's upper rank and the bench's nearest rank part ways on most of them.
public struct RankSample: Sendable, CustomTestStringConvertible {
  /// What sort of sample it is.
  public let name: String
  /// Its values, in the order a test hands them over.
  public let values: [Int]
  /// The upper rank's 50th and 95th percentiles, nil for an empty sample.
  public let upper: (p50: Int, p95: Int)?
  /// The nearest rank's 50th and 95th percentiles, nil for an empty sample.
  public let nearest: (p50: Int, p95: Int)?

  /// The samples: empty, one value, an odd and an even count, and the 20 and 40 values of the bench's comparisons,
  /// each out of order, so a rule that sorts is seen to.
  public static let all = [
    RankSample(name: "empty", values: [], upper: nil, nearest: nil),
    RankSample(name: "one value", values: [7], upper: (7, 7), nearest: (7, 7)),
    RankSample(name: "an odd count", values: [5, 1, 4, 2, 3], upper: (3, 5), nearest: (3, 5)),
    RankSample(name: "an even count", values: [6, 1, 5, 2, 4, 3], upper: (4, 6), nearest: (3, 6)),
    RankSample(name: "twenty values", values: downFrom(20), upper: (11, 20), nearest: (10, 19)),
    RankSample(name: "forty values", values: downFrom(40), upper: (21, 39), nearest: (20, 38)),
  ]

  // The values from `largest` down to 1.
  private static func downFrom(_ largest: Int) -> [Int] {
    Array(stride(from: largest, through: 1, by: -1))
  }

  /// Its name, for the test's report.
  public var testDescription: String {
    name
  }
}
