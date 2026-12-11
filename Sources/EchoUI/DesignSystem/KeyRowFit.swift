import SwiftUI

/// How the keys row stands at a width: the person's keys in three parts, a left card that stays, a middle of their
/// keys, and a right card with More and the arrows that stays. Where every key fits on one glass, nothing scrolls: the
/// left and middle keys stand at the leading end with a line between them and the right card's at the trailing end, on
/// two glasses apart where a cell is spare, and the arrows as four keys where three are. Where they don't, the row is
/// three cards a gap apart, the arrows one pad, and the middle scrolls sideways, showing its whole keys and part of the
/// next, so a key waiting there shows; where that leaves fewer than two whole keys, the left card's keys lead the
/// middle's and the row is two cards. The width decides, never the device. More's tray holds More's keys in the
/// person's order, in lines as many cells wide as the row: F-keys in fours never split, and no key alone on the last
/// line. Pure, given the row's width, a key's width at the person's text size and the person's keys, so it holds at any
/// width: a phone's, a folded Duo's, a window beside another.
enum KeyRowFit {
  /// The row as it lays out.
  struct Layout: Equatable {
    /// Whether it fits on one glass, scrolls in three cards, or in two.
    var mode: KeyRowMode
    /// The left card's keys: where it fits, the keys before the line at the leading end.
    var left: [KeyRowKey]
    /// The middle's keys, in order.
    var middle: [KeyRowKey]
    /// The right card's keys across, the arrows as four keys or their pad.
    var right: [KeyRowKey]
    /// Whether the row stands as two glasses apart, with the picture between: when it fits with a cell to spare.
    var apart = false
    /// How many of the middle's keys show whole while it scrolls.
    var whole = 0
    /// How much of the next key shows, cut at the middle's edge, of a key's width.
    var cut: CGFloat = 0
    /// The room either side of the middle card, beyond the cards' gap: what is left of its room under a key.
    var spare = EdgeInsets()

    /// Whether the middle scrolls.
    var scrolls: Bool {
      mode != .fits
    }

    /// Every key on the row, across.
    var keys: [KeyRowKey] {
      left + middle + right
    }
  }

  /// The four arrows, in their order across, where they stand in place of the pad.
  static let fourArrows: [KeyRowKey] = [.left, .up, .down, .right]

  // F-keys go in fours, never split across two lines.
  private static let functionRun = 4
  // The cards' padding at both their sides and the gaps between them, for three cards and for two.
  private static let threeCards = KeyRowLayout.padding * 6 + KeyRowLayout.cardGap * 2
  private static let twoCards = KeyRowLayout.padding * 4 + KeyRowLayout.cardGap

  /// A key's width at the person's text size: as scaled, but never under the touch minimum, nor over the most a key
  /// grows.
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

  /// The row's layout.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - scaled: A key's width, as scaled.
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right card's keys, the arrows as their pad (``KeyRowKey/arrows``).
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
      let four = right.contains(.arrows) && slots - count >= fourArrows.count - 1
      let used = count + (four ? fourArrows.count - 1 : .zero)
      return Layout(
        mode: .fits,
        left: left,
        middle: middle,
        right: right.flatMap { $0 == .arrows && four ? fourArrows : [$0] },
        apart: slots > used
      )
    }
    let three = width - threeCards - CGFloat(left.count + right.count) * key
    if !left.isEmpty, whole(three / key) >= 2 {
      return scrolling(.threeCards, room: three, key: key, left: left, middle: middle, right: right)
    }
    let two = width - twoCards - CGFloat(right.count) * key
    return scrolling(.twoCards, room: two, key: key, left: [], middle: left + middle, right: right)
  }

  /// More's tray, line by line, in the person's order: as many cells to a line as the row has, F-keys running in
  /// fours a line never splits, and a last line that would hold one key alone taking one from the line before.
  ///
  /// - Parameters:
  ///   - keys: More's keys, in order.
  ///   - cells: How many cells a line holds.
  /// - Returns: The lines.
  static func tray(_ keys: [KeyRowKey], cells: Int) -> [[KeyRowKey]] {
    var lines: [[KeyRowKey]] = []
    var line: [KeyRowKey] = []
    for run in runs(keys, cells: cells) {
      if line.count + run.count > cells {
        lines.append(line)
        line = []
      }
      line += run
    }
    if !line.isEmpty {
      lines.append(line)
    }
    let last = lines.count - 1
    if last > .zero, lines[last].count == 1, lines[last - 1].count > 2, let given = lines[last - 1].last,
      !isFunction(given)
    {
      lines[last - 1].removeLast()
      lines[last].insert(given, at: .zero)
    }
    return lines
  }

  // The middle scrolling in `room`: its whole keys, the cut of the next, and what is left either side of it, in halves
  // between the two gaps of three cards, or all in the one gap of two, so the row's leading edge stays in line.
  private static func scrolling(
    _ mode: KeyRowMode,
    room: CGFloat,
    key: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey]
  ) -> Layout {
    let shown = max(room, .zero) / key
    let whole = whole(shown)
    let cut = min(max(shown - CGFloat(whole), .zero), KeyRowLayout.cutMost)
    let rest = max(room - (CGFloat(whole) + cut) * key, .zero)
    let spare =
      mode == .threeCards
      ? EdgeInsets(top: .zero, leading: rest / 2, bottom: .zero, trailing: rest / 2)
      : EdgeInsets(top: .zero, leading: .zero, bottom: .zero, trailing: rest)
    return Layout(mode: mode, left: left, middle: middle, right: right, whole: whole, cut: cut, spare: spare)
  }

  // How many keys show whole in room for `shown` keys, so the next shows at least two fifths of itself.
  private static func whole(_ shown: CGFloat) -> Int {
    let whole = (shown - KeyRowLayout.cutLeast)
      .rounded(.down)
    return max(Int(whole), .zero)
  }

  // The keys in the runs no line breaks: F-keys side by side in fours, any other key alone; none longer than a line.
  private static func runs(_ keys: [KeyRowKey], cells: Int) -> [[KeyRowKey]] {
    let length = min(functionRun, cells)
    var runs: [[KeyRowKey]] = []
    for key in keys {
      if isFunction(key), let last = runs.last, last.allSatisfy(isFunction), last.count < length {
        runs[runs.count - 1].append(key)
      } else {
        runs.append([key])
      }
    }
    return runs
  }

  private static func isFunction(_ key: KeyRowKey) -> Bool {
    if case .function = key {
      return true
    }
    return false
  }
}
