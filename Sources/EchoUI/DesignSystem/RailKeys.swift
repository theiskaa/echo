/// The keys row's keys as the rail beside the picture holds them (``StageStand``): the keys' card, every key of the
/// row's left card and middle, or the shortcut keys in the middle's place while More has them swapped in, then More,
/// in the row's order, two to a line, More where the longer of the two pages puts it so a swap never moves it; and
/// under it the tools' card, the arrows' joystick and the on-screen keyboard's key, the keyboard's on the screen's edge
/// side, the joystick toward the picture. Pure.
enum RailKeys {
  /// The rail's two cards.
  struct Cards: Equatable {
    /// The keys' card, line by line, two to a line, the last alone where the count is odd; an empty cell where the
    /// shorter page leaves one before More.
    var keys: [[KeyRowKey?]]
    /// The tools' card, across.
    var tools: [KeyRowKey]
  }

  /// The cards for a row's keys.
  ///
  /// - Parameters:
  ///   - left: The row's left card's keys.
  ///   - middle: The row's middle's keys.
  ///   - shortcuts: The shortcut keys More swaps into the middle's place.
  ///   - swapped: Whether the shortcut keys stand there now.
  ///   - right: The row's right card's keys.
  ///   - side: Which side of the page the rail stands on.
  /// - Returns: The cards.
  static func cards(
    left: [KeyRowKey],
    middle: [KeyRowKey],
    shortcuts: [KeyRowKey] = [],
    swapped: Bool = false,
    right: [KeyRowKey],
    side: StageStand.Side
  ) -> Cards {
    let more: [KeyRowKey?] = right.filter { $0 == .more }
    let shown: [KeyRowKey?] = left + (swapped ? shortcuts : middle)
    let room = left.count + max(middle.count, shortcuts.count)
    let keys = shown + Array(repeating: nil, count: room - shown.count) + more
    let starts = stride(from: .zero, to: keys.count, by: RailLayout.columns)
    let lines = starts.map { start in
      Array(keys[start..<min(start + RailLayout.columns, keys.count)])
    }
    let tools = right.filter { $0 != .more }
    return Cards(keys: lines, tools: side == .leading ? tools.reversed() : tools)
  }
}
