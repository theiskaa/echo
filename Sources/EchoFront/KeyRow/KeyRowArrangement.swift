import EchoModel

/// Where the person's keys stand on the keys row: up to two in the left card, which stays; the middle's, which scroll
/// where they don't fit; the favorites, which More swaps into the middle; and whether the arrows show in the right
/// card. Pure.
package struct KeyRowArrangement: Equatable, Sendable {
  /// The left card's keys.
  package var left: [KeyRowKey]
  /// The middle's keys, in order.
  package var middle: [KeyRowKey]
  /// The favorites, in order: the shortcut keys More swaps into the middle in place of the person's.
  package var more: [KeyRowKey]
  /// Whether the arrows show in the right card.
  package var arrows: Bool

  /// Creates a row.
  ///
  /// - Parameters:
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - more: The favorites, in order.
  ///   - arrows: Whether the arrows show in the right card.
  package init(left: [KeyRowKey], middle: [KeyRowKey], more: [KeyRowKey], arrows: Bool) {
    self.left = left
    self.middle = middle
    self.more = more
    self.arrows = arrows
  }

  /// The keys in a part.
  package subscript(part: KeyRowPart) -> [KeyRowKey] {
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

  /// Whether Actions leads the row, first on the left: until the person places it among their own keys, so the way to
  /// the command palette is always on the row.
  package var leadsWithActions: Bool {
    !placed.contains(.palette)
  }

  /// Every key placed, in the parts' order.
  package var placed: [KeyRowKey] {
    left + middle + more
  }

  /// The part a key stands in.
  ///
  /// - Returns: Its part; nil where it stands in none.
  package func part(of key: KeyRowKey) -> KeyRowPart? {
    KeyRowPart.allCases.first { self[$0].contains(key) }
  }
}
