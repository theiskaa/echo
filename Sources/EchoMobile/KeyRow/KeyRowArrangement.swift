import EchoUI

/// Where the person's keys stand on the keys row: up to two in the left card, which stays; the middle's, which scroll
/// where they don't fit; the favorites, which More swaps into the middle; and whether the arrows show in the right
/// card. Pure.
nonisolated struct KeyRowArrangement: Equatable, Sendable {
  /// The left card's keys.
  var left: [KeyRowKey]
  /// The middle's keys, in order.
  var middle: [KeyRowKey]
  /// The favorites, in order: the shortcut keys More swaps into the middle in place of the person's.
  var more: [KeyRowKey]
  /// Whether the arrows show in the right card.
  var arrows: Bool

  /// The keys in a part.
  subscript(part: KeyRowPart) -> [KeyRowKey] {
    get {
      switch part {
      case .left: left
      case .middle: middle
      case .more: more
      }
    }
    set {
      switch part {
      case .left: left = newValue
      case .middle: middle = newValue
      case .more: more = newValue
      }
    }
  }

  /// Every key placed, in the parts' order.
  var placed: [KeyRowKey] {
    left + middle + more
  }

  /// The part a key stands in.
  ///
  /// - Returns: Its part; nil where it stands in none.
  func part(of key: KeyRowKey) -> KeyRowPart? {
    KeyRowPart.allCases.first { self[$0].contains(key) }
  }
}
