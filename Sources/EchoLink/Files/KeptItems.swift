import Foundation

/// Where items that arrived whole are once moved to where they stay: those that moved, at their new place, and those
/// that couldn't be, where they arrived. What is left where it arrived goes with the folder it arrived in, so it is
/// never handed over. An item in neither list moved, to a place that can't be told for sure, as into a folder renamed
/// meanwhile.
public struct KeptItems: Equatable, Sendable {
  /// Where each item that moved is now, in the order they came.
  public var moved: [URL]
  /// Each item that couldn't be moved, where it arrived, in the order they came.
  public var left: [URL]

  /// Whether every item moved.
  public var isWhole: Bool {
    left.isEmpty
  }

  /// Creates the outcome from its lists.
  ///
  /// - Parameters:
  ///   - moved: Where each item that moved is now, of those whose place can be told.
  ///   - left: Each item that couldn't be moved, where it arrived.
  public init(moved: [URL], left: [URL] = []) {
    self.moved = moved
    self.left = left
  }

  /// Creates the outcome from each item and where it moved to.
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - places: Where each moved to, in the same order; nil, or none given, for one that couldn't be moved.
  public init(_ items: [URL], movedTo places: [URL?]) {
    let pairs = items.indices.map { (items[$0], places.indices.contains($0) ? places[$0] : nil) }
    moved = pairs.compactMap(\.1)
    left = pairs.filter { $0.1 == nil }
      .map(\.0)
  }
}
