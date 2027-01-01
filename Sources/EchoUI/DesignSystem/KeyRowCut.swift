import SwiftUI

/// Where a scrolling middle of the keys row cuts its keys, scrolled to an offset: how much of a key shows at each edge,
/// none where the edge rests on a key's side or no key waits beyond it, whether keys wait past each, and which keys
/// show whole. Pure.
struct KeyRowCut: Equatable {
  /// How much of the key cut at the leading edge shows; none where none is cut.
  var leading: CGFloat = 0
  /// How much of the key cut at the trailing edge shows; none where none is cut.
  var trailing: CGFloat = 0
  /// Whether keys wait past the leading edge, and past the trailing one.
  private(set) var waitsBefore = false
  private(set) var waitsAfter = false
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
    end = offset + view
    start = offset
    waitsBefore = offset > Self.slack
    waitsAfter = content - end > Self.slack
    let hidden = offset.truncatingRemainder(dividingBy: key)
    if hidden > Self.slack, key - hidden > Self.slack {
      leading = key - hidden
    }
    let shown = end.truncatingRemainder(dividingBy: key)
    if waitsAfter, shown > Self.slack, key - shown > Self.slack {
      trailing = shown
    }
  }

  /// Where the key at `index` stands against the part in view that the pins at the edges leave.
  ///
  /// - Parameters:
  ///   - index: The key's place among the middle's keys.
  ///   - leading: How many keys are pinned over the leading edge.
  ///   - trailing: How many keys are pinned over the trailing edge.
  /// - Returns: Whether it shows whole, or the edge it is cut at or beyond.
  func side(of index: Int, leading: Int, trailing: Int) -> KeyRowCutSide {
    let left = CGFloat(index) * key
    if left + key > end - CGFloat(trailing) * key + Self.slack {
      return .after
    }
    return left < start + CGFloat(leading) * key - Self.slack ? .before : .inView
  }
}
