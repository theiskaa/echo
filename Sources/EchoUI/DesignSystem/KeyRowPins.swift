import SwiftUI

/// The modifiers a scrolling middle of the keys row pins to its edges: one on that isn't whole in view, cut at an edge
/// or scrolled out, or under another pin there, stands on a cell of its own at the edge on its side, so a latch never
/// hides, nor shows in part. A pin stays while a finger holds it, so a tap on it steps its latch. One less than the
/// whole keys the middle shows, and one at least, for both sides together, the leading side's first and those nearest
/// the edge first; any more latched show as a dot on the last pin. Pure, given the middle's keys, their latches and
/// where the scroll stands.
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
    let cap = max(whole - 1, 1)
    var pins = KeyRowPins()
    // Each pin covers a cell at its edge, so what it leaves in view may pin a key more.
    while true {
      var before: [KeyRowKey] = []
      var after: [KeyRowKey] = []
      for (index, each) in keys.enumerated() where (latches[each] ?? .off) != .off {
        switch cut.side(of: index, leading: pins.leading.count, trailing: pins.trailing.count) {
        case .inView: continue
        case .before: before.insert(each, at: .zero)
        case .after: after.append(each)
        }
      }
      let leading = Array(before.prefix(cap))
      let trailing = Array(after.prefix(cap - leading.count))
      let more = leading.count + trailing.count < before.count + after.count
      let next = KeyRowPins(leading: leading, trailing: trailing, more: more)
      guard next.leading.count + next.trailing.count > pins.leading.count + pins.trailing.count else {
        return next
      }
      pins = next
    }
  }
}
