import SwiftUI

/// Which keys of the keys row stand on it at a width, and how the rest fall into More's tray: never a row that scrolls
/// or pages, as a key that presses when the finger lands would stop a sideways scroll or press at the start of each.
/// The row holds two groups, Esc, Tab and the modifiers at its leading end, and Paste, the mode, More, the arrows and
/// Keyboard at its trailing end; when room runs short, the keys go in a set order, the modifiers last of all but
/// Keyboard, More and Esc. The tray holds what went, then the F-keys, then the keys that edit and move through a
/// document, Paste at their head when it went too, then the system's keys: a group shares a line with the one before
/// when it fits there whole, or runs on from it when it holds one key alone, a group's last line takes a key from the
/// line before rather than hold one alone, and no key stands alone on a line where it fits on the next or the one
/// before. Pure, given the row's width, a key's width at the person's text size, the keys present and those More holds,
/// so it holds at any width: a phone's, a folded Duo's, a window beside another.
enum KeyRowFit {
  /// The row as it lays out.
  struct Layout: Equatable {
    /// The leading group, in blocks with a line between them: Esc and Tab, then the modifiers.
    var leading: [[KeyRowKey]]
    /// The trailing group, across.
    var trailing: [KeyRowKey]
    /// Whether the two groups stand apart, each on its own glass at its end of the row, with the picture between:
    /// when every key fits with a cell to spare.
    var apart: Bool
    /// More's tray, line by line, each line in blocks with a line between them.
    var tray: [[[KeyRowKey]]]

    /// Every key on the row, across.
    var keys: [KeyRowKey] {
      leading.flatMap(\.self) + trailing
    }

    /// Every key in the tray, in reading order.
    var trayKeys: [KeyRowKey] {
      tray.flatMap { $0.flatMap(\.self) }
    }
  }

  /// The four arrows, in their order across, where they stand in place of the pad.
  static let fourArrows: [KeyRowKey] = [.left, .up, .down, .right]

  // The leading group's blocks across.
  private static let leading: [[KeyRowKey]] = [[.escape, .tab], [.control, .option, .command, .shift]]
  // The trailing group across, with the arrows as their pad.
  private static let trailing: [KeyRowKey] = [.paste, .mode, .more, .arrows, .keyboard]
  // What stays on the row when room runs short, first to last; the four arrows in place of the pad come after all of
  // these.
  private static let staying: [KeyRowKey] = [
    .keyboard, .more, .escape, .control, .command, .arrows, .shift, .option, .tab, .paste, .mode,
  ]
  // The keys that stand whatever the width.
  private static let standing: Set<KeyRowKey> = [.more, .keyboard]
  // F-keys go in fours, never split across two lines.
  private static let functionRun = 4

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

  /// How many cells stand side by side in a row this wide: one at least.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - key: A key's width, as scaled.
  /// - Returns: How many.
  static func slots(width: CGFloat, key: CGFloat) -> Int {
    let fits = (width - KeyRowLayout.padding * 2) / Self.key(key)
    return max(1, Int(fits.rounded(.down)))
  }

  /// The row's layout and More's tray.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - key: A key's width, as scaled.
  ///   - present: The keys the row can hold; More stands whatever else is left out, as only it reaches the F-keys.
  ///   - more: The keys More always holds, in their order, after the row's that didn't fit.
  /// - Returns: The layout.
  static func layout(width: CGFloat, key: CGFloat, present: Set<KeyRowKey>, more: [KeyRowKey]) -> Layout {
    let present = present.union([.more])
    let slots = slots(width: width, key: key)
    let candidates = staying.filter(present.contains)
    let kept = Set(candidates.prefix(max(slots, standing.intersection(present).count)))
    let all = kept.count == candidates.count
    let four = all && kept.contains(.arrows) && slots - kept.count >= fourArrows.count - 1
    let used = kept.count + (four ? fourArrows.count - 1 : .zero)
    let left = (leading.flatMap(\.self) + trailing)
      .filter { present.contains($0) && !kept.contains($0) }
    // Paste, when it went, heads the keys that edit; the rest of the row's keys that went stand first.
    let first = left.filter { kind($0) != .editing }
    let groups = ([first] + groups(left.filter { kind($0) == .editing } + more))
      .filter { !$0.isEmpty }
    return Layout(
      leading: leading.map { $0.filter(kept.contains) }
        .filter { !$0.isEmpty },
      trailing: trailing.filter(kept.contains)
        .flatMap { $0 == .arrows && four ? fourArrows : [$0] },
      apart: all && slots > used,
      tray: lines(groups, cells: slots)
    )
  }

  // The tray's keys in their groups, in this order: the F-keys, the keys that edit and move through a document, the
  // system's keys; each keeps the order it came in.
  private static func groups(_ keys: [KeyRowKey]) -> [[KeyRowKey]] {
    Group.allCases.map { kind in
      keys.filter { Self.kind($0) == kind }
    }
  }

  // The tray's groups, in their order.
  private enum Group: CaseIterable {
    case function
    case editing
    case system
  }

  // Which of the tray's groups a key goes in.
  private static func kind(_ key: KeyRowKey) -> Group {
    switch key {
    case .function: .function
    case .paste, .forwardDelete, .home, .end, .pageUp, .pageDown: .editing
    default: .system
    }
  }

  // The groups in lines `cells` wide: a group shares the line before when it fits there whole; else it runs on from
  // the line before when that holds one key alone, or from a line of its own, over as many as it needs, F-keys breaking
  // only between fours. A key left alone on a line then joins the line after it, at its start, or else the one before,
  // at its end, where it fits.
  private static func lines(_ groups: [[KeyRowKey]], cells: Int) -> [[[KeyRowKey]]] {
    var lines: [[[KeyRowKey]]] = []
    for group in groups {
      if let last = lines.last, last.joined().count + group.count <= cells {
        lines[lines.count - 1].append(group)
        continue
      }
      var line = lines.last?.joined().count == 1 ? lines.removeLast() : []
      var block: [KeyRowKey] = []
      var made = 0
      for run in runs(group, cells: cells) {
        if line.joined().count + block.count + run.count > cells {
          lines.append(block.isEmpty ? line : line + [block])
          made += block.isEmpty ? .zero : 1
          line = []
          block = []
        }
        block += run
      }
      lines.append(line + [block])
      if made > .zero {
        givingTheLastKey(&lines)
      }
    }
    return joiningLoneKeys(lines, cells: cells)
  }

  // A group's last line, run on from the line before, holding one key: the line before gives it its last key, where
  // that leaves it two and the key isn't one of the F-keys' fours.
  private static func givingTheLastKey(_ lines: inout [[[KeyRowKey]]]) {
    let last = lines.count - 1
    guard lines[last].joined().count == 1, let given = lines[last - 1].last, given.count > 2,
      let key = given.last, kind(key) != .function
    else {
      return
    }
    lines[last - 1][lines[last - 1].count - 1].removeLast()
    lines[last][lines[last].startIndex].insert(key, at: .zero)
  }

  // Each line holding one key alone, joined to the line after it, at its start, where the key fits there, or else to
  // the one before, at its end.
  private static func joiningLoneKeys(_ lines: [[[KeyRowKey]]], cells: Int) -> [[[KeyRowKey]]] {
    var lines = lines
    var index = lines.startIndex
    while index < lines.endIndex {
      let line = lines[index]
      guard line.joined().count == 1 else {
        index += 1
        continue
      }
      if index + 1 < lines.endIndex, lines[index + 1].joined().count < cells {
        lines[index + 1].insert(contentsOf: line, at: .zero)
        lines.remove(at: index)
      } else if index > lines.startIndex, lines[index - 1].joined().count < cells {
        lines[index - 1].append(contentsOf: line)
        lines.remove(at: index)
      } else {
        index += 1
      }
    }
    return lines
  }

  // A group in the runs no line breaks: F-keys in fours, any other key alone; none longer than a line.
  private static func runs(_ group: [KeyRowKey], cells: Int) -> [[KeyRowKey]] {
    let length = group.allSatisfy { kind($0) == .function } ? min(functionRun, cells) : 1
    return stride(from: 0, to: group.count, by: length)
      .map { Array(group[$0..<min($0 + length, group.count)]) }
  }
}
