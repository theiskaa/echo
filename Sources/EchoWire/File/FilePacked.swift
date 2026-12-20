import Foundation

/// The next bytes of the block before: a slice of its packed bytes, never past the packed length it named.
public struct FilePacked: FileBytes {
  static let kind: UInt8 = 11

  /// The block's bytes.
  public let bytes: Data

  /// A slice of a block; nil when it is empty or longer than ``FileData/longest``.
  ///
  /// - Parameter bytes: The block's bytes.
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
