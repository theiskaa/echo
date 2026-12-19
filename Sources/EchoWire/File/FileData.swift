import Foundation

/// The next bytes of the file whose entry came before.
public struct FileData: FileBytes {
  static let kind: UInt8 = 5
  /// The most bytes one piece carries: the largest piece the side pace hands over, well inside the transfer's credit.
  public static let longest = 64 * 1024

  /// The bytes.
  public let bytes: Data

  /// A piece of a file; nil when it is empty or longer than ``longest``.
  public init?(_ bytes: Data) {
    guard Self.isAllowed(bytes.count) else {
      return nil
    }
    self.bytes = bytes
  }

  init(within bytes: Data) {
    self.bytes = bytes
  }
}
