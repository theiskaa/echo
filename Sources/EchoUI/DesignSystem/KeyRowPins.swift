import SwiftUI

/// The modifiers a scrolling middle of the keys row pins to its edges: one held for the next key or locked that isn't
/// whole in view, cut at an edge or scrolled out, stands on a cell of its own at the edge on its side, so a latch never
/// hides. At most one less than the whole keys the middle shows, for both sides together, the leading side's first and
/// those nearest the edge first; any more latched show as a dot on the last pin. A modifier held by a finger is in view
/// and never pins. Pure, given the middle's keys, their latches and where the scroll stands.
struct KeyRowPins: Equatable {
  /// The keys pinned at the leading edge, from the edge in.
  var leading: [KeyRowKey] = []
  /// The keys pinned at the trailing edge, from the edge in.
  var trailing: [KeyRowKey] = []
  /// Whether more are latched out of sight than pin, which the last pin marks with a dot.
  var more = false

  /// The pins of a middle scrolled to `offset`.
  ///
  /// - Parameters:
  ///   - keys: The middle's keys, in order.
  ///   - latches: Each modifier's latch.
  ///   - key: A key's width.
  ///   - offset: How far the middle has scrolled from its start.
  ///   - view: How wide the part in view is.
  ///   - whole: How many keys the middle shows whole.
  /// - Returns: The pins.
  static func of(
    _ keys: [KeyRowKey],
    latches: [KeyRowKey: Latch],
    key: CGFloat,
    offset: CGFloat,
    view: CGFloat,
    whole: Int
  ) -> KeyRowPins {
    let cut = KeyRowCut(count: keys.count, key: key, offset: offset, view: view)
    var before: [KeyRowKey] = []
    var after: [KeyRowKey] = []
    for (index, each) in keys.enumerated() where latches[each] == .once || latches[each] == .locked {
      if cut.isWhole(index) {
        continue
      }
      if cut.isAfter(index) {
        after.append(each)
      } else {
        before.insert(each, at: .zero)
      }
    }
    let cap = max(whole - 1, .zero)
    let leading = Array(before.prefix(cap))
    let trailing = Array(after.prefix(cap - leading.count))
    return KeyRowPins(
      leading: leading,
      trailing: trailing,
      more: leading.count + trailing.count < before.count + after.count && cap > .zero
    )
  }
}
