import SwiftUI

/// How the keys row stands at a width, the width deciding, never the device: every key on one glass or two apart, or,
/// where they don't fit, packed closer in three cards or two with the middle scrolling; and More's tray in lines. Pure.
enum KeyRowFit {
  /// The row as it lays out.
  struct Layout: Equatable {
    /// How its keys stand.
    enum Stand: Equatable {
      /// Every key on one glass.
      case glass
      /// Every key on two glasses apart, with the picture between: when they fit with a cell to spare.
      case apart
      /// The keys packed closer in cards a gap apart, as where they don't all fit at a key's width, every one showing.
      case packed
      /// Packed, with the middle scrolling, as its keys still don't all show.
      case scrolling
    }

    /// How its keys stand.
    var stand: Stand
    /// The left card's keys: where it fits, the keys before the line at the leading end.
    var left: [KeyRowKey]
    /// The middle's keys, in order.
    var middle: [KeyRowKey]
    /// The right card's keys across, the arrows as their joystick.
    var right: [KeyRowKey]
    /// A key's width and height.
    var key: CGFloat
    /// A packed key's width: a key's where the keys don't pack.
    var pitch: CGFloat
    /// How many of the middle's keys show whole.
    var whole = 0
    /// How much of the next key shows, cut at the middle's edge, of its width.
    var cut: CGFloat = 0

    /// Whether the middle scrolls.
    var scrolls: Bool {
      stand == .scrolling
    }

    /// The layout as the row tells it: every key showing, or the middle scrolling in three cards or two.
    var mode: KeyRowMode {
      guard scrolls else {
        return .fits
      }
      return left.isEmpty ? .twoCards : .threeCards
    }

    /// Every key on the row, across.
    var keys: [KeyRowKey] {
      left + middle + right
    }

    /// A key's width on the row: where the keys pack, the pitch, but the joystick, which a finger slides on, and a key
    /// alone in its card, whose card stays round, keep a key's.
    ///
    /// - Parameter each: The key.
    /// - Returns: Its width.
    func width(of each: KeyRowKey) -> CGFloat {
      keepsWidth(each) ? key : pitch
    }

    // Whether a key keeps a key's width where the keys pack.
    fileprivate func keepsWidth(_ each: KeyRowKey) -> Bool {
      each == .arrows || left == [each] || middle == [each] || right == [each]
    }
  }

  /// A key's size at the person's text size: as scaled, but never under the touch minimum, nor over the most a key
  /// grows. Where the keys pack, a cell is narrower across (``Layout/width(of:)``).
  ///
  /// - Parameter scaled: The key's width, scaled with the text.
  /// - Returns: Its width.
  static func key(_ scaled: CGFloat) -> CGFloat {
    min(max(scaled, KeyRowLayout.key), KeyRowLayout.keyMost)
  }

  /// The row's height, keys this wide in it.
  ///
  /// - Parameter key: A key's width, as scaled.
  /// - Returns: Its height.
  static func height(key: CGFloat) -> CGFloat {
    Self.key(key) + KeyRowLayout.padding * 2
  }

  /// How many cells stand side by side on one glass this wide: one at least.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - key: A key's width, as scaled.
  /// - Returns: How many.
  static func slots(width: CGFloat, key: CGFloat) -> Int {
    let fits = (width - KeyRowLayout.padding * 2) / Self.key(key)
    return max(1, Int(fits.rounded(.down)))
  }

  /// The row's layout. Where its keys don't fit at a key's width they pack closer: the left card keeps its last key
  /// alone and the keys before it lead the middle, and the middle's keys spread to fill the room the cards leave it,
  /// whole keys and the cut of the next where it scrolls. Where the middle would show fewer than two keys whole, the
  /// left card's keys join it.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - scaled: A key's width, as scaled.
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right card's keys, the arrows as their joystick (``KeyRowKey/arrows``).
  /// - Returns: The layout.
  static func layout(
    width: CGFloat,
    key scaled: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey]
  ) -> Layout {
    let key = Self.key(scaled)
    let slots = slots(width: width, key: key)
    let count = left.count + middle.count + right.count
    if count <= slots {
      let stand: Layout.Stand = slots > count ? .apart : .glass
      return Layout(stand: stand, left: left, middle: middle, right: right, key: key, pitch: key)
    }
    let lead = Array(left.suffix(1))
    let three = packed(width: width, key: key, left: lead, middle: Array(left.dropLast()) + middle, right: right)
    if !lead.isEmpty, !three.scrolls || three.whole >= 2 {
      return three
    }
    return packed(width: width, key: key, left: [], middle: left + middle, right: right)
  }

  /// More's tray, line by line, in the person's order: as few lines as the row's cells allow, the keys shared among
  /// them so two lines differ by one key at most, the longer first. Where a line holds three cells or more, no key
  /// stands alone; at two, an odd count leaves one.
  ///
  /// - Parameters:
  ///   - keys: More's keys, in order.
  ///   - cells: The most cells a line holds, one at least.
  /// - Returns: The lines.
  static func tray(_ keys: [KeyRowKey], cells: Int) -> [[KeyRowKey]] {
    let count = (keys.count + cells - 1) / cells
    guard count > .zero else {
      return []
    }
    let (across, longer) = keys.count.quotientAndRemainder(dividingBy: count)
    var lines: [[KeyRowKey]] = []
    var rest = keys[...]
    for line in 0..<count {
      let length = across + (line < longer ? 1 : .zero)
      lines.append(Array(rest.prefix(length)))
      rest = rest.dropFirst(length)
    }
    return lines
  }

  /// A cell's width in More's tray: the tray's width inside its padding, shared by its longest line's cells, so they
  /// spread across it, but never narrower than a key.
  ///
  /// - Parameters:
  ///   - width: The tray's width, as the row's, its padding included.
  ///   - key: A key's width, as scaled.
  ///   - lines: Its lines (``tray(_:cells:)``), the first as long as any.
  /// - Returns: The width.
  static func trayCell(width: CGFloat, key: CGFloat, lines: [[KeyRowKey]]) -> CGFloat {
    max((width - KeyRowLayout.padding * 2) / CGFloat(lines.first?.count ?? 1), Self.key(key))
  }

  // The keys packed in cards a gap apart, the middle's sharing the room left with the side cards' packed keys at one
  // pitch, no closer than the least: every key where they fit, else as many whole as leave the next cut by two fifths
  // to a half of itself. A middle of one key keeps a key's width and shows whole.
  private static func packed(
    width: CGFloat,
    key: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey]
  ) -> Layout {
    var row = Layout(stand: .packed, left: left, middle: middle, right: right, key: key, pitch: key)
    let sides = (left + right)
      .filter { !row.keepsWidth($0) }
      .count
    let flowing = middle.filter { !row.keepsWidth($0) }.count
    let kept = CGFloat(row.keys.count - sides - flowing)
    let cards = CGFloat(left.isEmpty ? 2 : 3)
    let room = width - cards * KeyRowLayout.padding * 2 - (cards - 1) * KeyRowLayout.cardGap - kept * key
    let shown = max(room / (key * KeyRowLayout.packedKey) - CGFloat(sides), .zero)
    row.whole = middle.count
    if shown < CGFloat(flowing) {
      row.stand = .scrolling
      row.whole = whole(shown)
      row.cut = min(shown - CGFloat(row.whole), KeyRowLayout.cutMost)
    }
    let across = CGFloat(sides + min(row.whole, flowing)) + row.cut
    row.pitch = across > .zero ? min(max(room, .zero) / across, key) : key
    return row
  }

  // How many keys show whole in room for `shown` keys, so the next shows at least two fifths of itself.
  private static func whole(_ shown: CGFloat) -> Int {
    let whole = (shown - KeyRowLayout.cutLeast)
      .rounded(.down)
    return max(Int(whole), .zero)
  }
}
