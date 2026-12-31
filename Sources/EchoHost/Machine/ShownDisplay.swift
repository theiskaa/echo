import CoreGraphics

/// One of this Mac's displays, and where it is among them.
struct ShownDisplay: Equatable, Sendable {
  /// Its id.
  let id: UInt32
  /// Where it is, in global points from the top left.
  let bounds: CGRect

  /// Displays as they stand now.
  ///
  /// - Parameter ids: Their ids.
  /// - Returns: Each, in the same order.
  static func all(_ ids: [UInt32]) -> [ShownDisplay] {
    ids.map { ShownDisplay(id: $0, bounds: CGDisplayBounds($0)) }
  }
}
