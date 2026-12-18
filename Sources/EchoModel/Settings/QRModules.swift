/// A QR code as its modules: how many a side, and which are dark, row by row from the top left. A view draws it from
/// these, so it is sharp at any size.
public struct QRModules: Hashable, Sendable {
  /// How many modules the code has a side.
  public let side: Int
  /// Whether each module is dark, row by row from the top left.
  public let dark: [Bool]

  /// Creates a code; nil unless there are exactly `side` rows of `side` modules.
  ///
  /// - Parameters:
  ///   - side: How many modules a side.
  ///   - dark: Whether each module is dark, row by row.
  public init?(side: Int, dark: [Bool]) {
    guard side > 0, dark.count == side * side else {
      return nil
    }
    self.side = side
    self.dark = dark
  }
}
