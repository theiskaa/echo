import SwiftUI

/// Where a scrolling middle of the keys row cuts its keys, scrolled to an offset: how much of a key shows at each edge,
/// none where the edge rests on a key's side or no key waits beyond it, and which keys show whole. Pure.
struct KeyRowCut: Equatable {
  /// How much of the key cut at the leading edge shows; none where none is cut.
  var leading: CGFloat = 0
  /// How much of the key cut at the trailing edge shows; none where none is cut.
  var trailing: CGFloat = 0
  // The part in view, from the keys' start.
  private var start: CGFloat = 0
  private var end: CGFloat = 0
  private var key: CGFloat = 1

  // Half a point either way, so a key resting on an edge counts as in view.
  private static let slack: CGFloat = 0.5

  /// The cuts of `count` keys `key` wide, scrolled to `offset`, `view` of them in view.
  ///
  /// - Parameters:
  ///   - count: How many keys the middle has.
  ///   - key: A key's width.
  ///   - offset: How far it has scrolled from its start.
  ///   - view: How wide the part in view is.
  init(count: Int, key: CGFloat, offset: CGFloat, view: CGFloat) {
    guard key > .zero else {
      return
    }
    let content = CGFloat(count) * key
    let offset = min(max(offset, .zero), max(content - view, .zero))
    self.key = key
    start = offset
    end = offset + view
    let hidden = offset.truncatingRemainder(dividingBy: key)
    if hidden > Self.slack, key - hidden > Self.slack {
      leading = key - hidden
    }
    let shown = end.truncatingRemainder(dividingBy: key)
    if content - end > Self.slack, shown > Self.slack, key - shown > Self.slack {
      trailing = shown
    }
  }

  /// Whether the key at `index` shows whole.
  ///
  /// - Returns: Whether it does.
  func isWhole(_ index: Int) -> Bool {
    let left = CGFloat(index) * key
    return left >= start - Self.slack && left + key <= end + Self.slack
  }

  /// Whether the key at `index` lies after the part in view, cut at its trailing edge or beyond it.
  ///
  /// - Returns: Whether it does.
  func isAfter(_ index: Int) -> Bool {
    CGFloat(index + 1) * key > end + Self.slack
  }
}
