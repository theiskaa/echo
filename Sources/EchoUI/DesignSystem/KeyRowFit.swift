import SwiftUI

/// Which keys of the keys row stand on its first page at a width, and how the rest fall into More's pages: pages as
/// wide as the row, never a row that scrolls, as a key that presses when the finger lands would stop a sideways scroll
/// or press at the start of each. The order across never changes, only what stays. Pure, given the row's width, a
/// key's width at the person's text size and the keys present, so it holds at any width: a phone's, a folded Duo's, a
/// window beside another.
public enum KeyRowFit {
  /// One page of the row.
  public struct Page: Equatable, Sendable {
    /// The keys from the row's leading edge, in their order across.
    public var leading: [KeyRowKey]
    /// The keys at its trailing end: on the first page the mode, Paste, More and Keyboard; on More's, More and
    /// Keyboard, which stand at the same place on every page.
    public var trailing: [KeyRowKey]

    /// Every key on the page, across.
    public var keys: [KeyRowKey] {
      leading + trailing
    }
  }

  /// The keys More always holds, after the first page's keys that didn't fit: F1 to F12, ⌦, Home, End, Page Up and Page
  /// Down, Switch Apps and Spotlight.
  public static let moreKeys: [KeyRowKey] =
    functionKeys + [.forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight]

  /// The four arrows, in their order across, where they stand in place of the pad.
  public static let fourArrows: [KeyRowKey] = [.left, .up, .down, .right]

  // F1 to F12.
  private static let functionKeys = (1...12)
    .map(KeyRowKey.function)
  // The first page's order across, with the arrows as their pad.
  private static let across: [KeyRowKey] = [
    .escape, .tab, .control, .option, .command, .shift, .arrows, .mode, .paste, .more, .keyboard,
  ]
  // What stays on the first page when room runs short, first to last; the four arrows in place of the pad come after
  // all of these.
  private static let staying: [KeyRowKey] = [
    .keyboard, .more, .escape, .control, .command, .arrows, .tab, .option, .shift, .mode, .paste,
  ]
  // The first page's keys at its trailing end.
  private static let trailing: Set<KeyRowKey> = [.mode, .paste, .more, .keyboard]
  // The keys that stand at the trailing end of every page, More first.
  private static let standing: [KeyRowKey] = [.more, .keyboard]

  /// A key's width at the person's text size: as scaled, but never under the touch minimum, nor over the most a key
  /// grows.
  ///
  /// - Parameter scaled: The key's width, scaled with the text.
  /// - Returns: Its width.
  public static func key(_ scaled: CGFloat) -> CGFloat {
    min(max(scaled, KeyRowLayout.key), KeyRowLayout.keyMost)
  }

  /// The row's height, keys this wide in it.
  ///
  /// - Parameter key: A key's width, as scaled.
  /// - Returns: Its height.
  public static func height(key: CGFloat) -> CGFloat {
    Self.key(key) + KeyRowLayout.padding * 2
  }

  /// How many keys stand side by side in a row this wide: one at least.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - key: A key's width, as scaled.
  /// - Returns: How many.
  static func slots(width: CGFloat, key: CGFloat) -> Int {
    let room = width - KeyRowLayout.padding * 2 + KeyRowLayout.gap
    let fits = room / (Self.key(key) + KeyRowLayout.gap)
    return max(1, Int(fits.rounded(.down)))
  }

  /// The row's pages: the first, then More's.
  ///
  /// - Parameters:
  ///   - width: The row's width, its padding included.
  ///   - key: A key's width, as scaled.
  ///   - present: The keys the row has; More stands whatever else is left out, as only it reaches the F-keys.
  /// - Returns: The pages, the first first.
  public static func pages(width: CGFloat, key: CGFloat, present: Set<KeyRowKey>) -> [Page] {
    let present = present.union([.more])
    let slots = slots(width: width, key: key)
    let standing = Self.standing.filter(present.contains)
    let candidates = staying.filter(present.contains)
    let kept = Set(candidates.prefix(max(slots, standing.count)))
    let fourFit = kept.count == candidates.count && kept.contains(.arrows) && slots - kept.count >= fourArrows.count - 1
    let first = across.filter(kept.contains)
      .flatMap { $0 == .arrows && fourFit ? fourArrows : [$0] }
    let firstPage = Page(
      leading: first.filter { !trailing.contains($0) },
      trailing: first.filter(trailing.contains)
    )
    let rest = across.filter { present.contains($0) && !kept.contains($0) } + moreKeys
    let room = max(1, slots - standing.count)
    let morePages = stride(from: 0, to: rest.count, by: room)
      .map { Page(leading: Array(rest[$0..<min($0 + room, rest.count)]), trailing: standing) }
    return [firstPage] + morePages
  }
}
