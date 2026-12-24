import Foundation

/// How much data comes a second, its number and its unit apart, so each can stand at its own size: "6.2" and "MB/s".
struct DataRate: Equatable {
  /// The number alone, never spelt out: "0", not "Zero".
  let count: String
  /// Its unit each second.
  let unit: String

  /// Creates the rate.
  ///
  /// - Parameter bytesPerSecond: The bytes of the last second.
  init(bytesPerSecond: Int) {
    let formatter = ByteCountFormatter()
    formatter.countStyle = .decimal
    formatter.allowsNonnumericFormatting = false
    formatter.includesUnit = false
    count = formatter.string(fromByteCount: Int64(bytesPerSecond))
    formatter.includesUnit = true
    formatter.includesCount = false
    unit = ViewerWords.bytes(formatter.string(fromByteCount: Int64(bytesPerSecond)))
  }
}
