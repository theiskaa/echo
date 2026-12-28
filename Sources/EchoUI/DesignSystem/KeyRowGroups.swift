import SwiftUI

/// The groups the keys row's middle reads in, the modifiers and the keys before and after them, as esc and tab: parted
/// by drawing each key a little off its cell's middle, toward its own group (``KeyRowLayout/groupGap``), and never so
/// far that the circles of two keys of a group come nearer than ``KeyRowLayout/groupClear``. The cells stay as they
/// are, so every point of the row still presses a key, and nothing scrolls or fits differently. An arrangement whose
/// modifiers stand among the other keys has no groups to part. Pure.
struct KeyRowGroups: Equatable {
  // How far each key is drawn off its cell's middle, those that are.
  private let shifts: [KeyRowKey: CGFloat]

  /// Parts a page.
  ///
  /// - Parameters:
  ///   - keys: Its keys, in order.
  ///   - key: A key's height, by which the gap grows with the text.
  ///   - cell: A key's cell across, which says how near two keys of a group may be drawn.
  init(_ keys: [KeyRowKey], key: CGFloat, cell: CGFloat) {
    let starts = keys.indices.dropFirst()
      .filter { keys[$0].isModifier != keys[$0 - 1].isModifier }
    guard !starts.isEmpty, starts.count <= KeyRowLayout.mostGroupGaps else {
      shifts = [:]
      return
    }
    let scale = key / KeyRowLayout.key
    let half = KeyRowLayout.groupGap / 2 * scale
    // How much nearer two keys of a group may be drawn than their cells stand.
    let give = max(cell - KeyRowFit.highlight(key: key) - KeyRowLayout.groupClear * scale, .zero)
    let edges = [keys.startIndex] + starts + [keys.endIndex]
    var shifts: [KeyRowKey: CGFloat] = [:]
    for (first, end) in zip(edges, edges.dropFirst()) {
      // The group's first key stands off the gap before it, its last off the gap after it, and those between evenly.
      let most = give * CGFloat(end - first - 1)
      let asked = (first == keys.startIndex ? .zero : half) + (end == keys.endIndex ? .zero : half)
      let part = end - first > 1 && asked > most ? most / asked : 1
      let lead = first == keys.startIndex ? .zero : half * part
      let trail = end == keys.endIndex ? .zero : -half * part
      for index in first..<end {
        let along = end - first == 1 ? 1.0 / 2 : CGFloat(index - first) / CGFloat(end - first - 1)
        shifts[keys[index]] = lead + (trail - lead) * along
      }
    }
    self.shifts = shifts
  }

  /// How far a key is drawn off its cell's middle.
  ///
  /// - Parameter key: The key.
  /// - Returns: The distance, toward the row's end where positive.
  func shift(_ key: KeyRowKey) -> CGFloat {
    shifts[key] ?? .zero
  }
}
