import SwiftUI

/// How far past its cell a key of the row's tools takes a finger, before it and after it: the arrows, the row's most
/// missed key, take a little of the Keyboard key's side, and the Keyboard key gets that back, and more, from the room
/// between the card and the window's edge, where no other key stands. So a near miss between the two is an arrow, and
/// neither is under a finger's 44 pt on a phone. Pure.
struct KeyRowReach: Equatable {
  /// Before its cell; below zero where a neighbour has some of it.
  var before = CGFloat.zero
  /// After its cell; below zero where a neighbour has some of it.
  var after = CGFloat.zero

  /// How far a key of the tools' card reaches.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - tools: The card's keys, in order.
  ///   - atEdge: Whether the card ends where the row does, the window's edge a margin after it.
  /// - Returns: How far; not at all where the arrows and the Keyboard key don't stand side by side.
  static func of(_ key: KeyRowKey, in tools: [KeyRowKey], atEdge: Bool) -> KeyRowReach {
    guard tools == [.arrows, .keyboard] else {
      return KeyRowReach()
    }
    switch key {
    case .arrows:
      return KeyRowReach(before: KeyRowLayout.padding, after: KeyRowLayout.arrowsShare)
    case .keyboard:
      let edge = atEdge ? KeyRowLayout.edgeReach : .zero
      return KeyRowReach(before: -KeyRowLayout.arrowsShare, after: KeyRowLayout.padding + edge)
    default:
      return KeyRowReach()
    }
  }

  /// The room a key takes a finger in.
  ///
  /// - Parameter cell: Where its cell stands.
  /// - Returns: The room, as tall as the cell.
  func room(_ cell: CGRect) -> CGRect {
    CGRect(x: cell.minX - before, y: cell.minY, width: cell.width + before + after, height: cell.height)
  }
}
