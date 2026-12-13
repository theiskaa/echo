/// The keys row's keys as the rail beside the picture holds them (``StageStand``): the keys' card, every key of the
/// row's left card and middle and More, in the row's order, two to a line; and under it the tools' card, the arrows'
/// joystick and the on-screen keyboard's key, the keyboard's on the screen's edge side, the joystick toward the
/// picture. Pure.
enum RailKeys {
  /// The rail's two cards.
  struct Cards: Equatable {
    /// The keys' card, line by line, two to a line, the last alone where the count is odd.
    var keys: [[KeyRowKey]]
    /// The tools' card, across.
    var tools: [KeyRowKey]
  }

  /// The cards for a row's keys.
  ///
  /// - Parameters:
  ///   - left: The row's left card's keys.
  ///   - middle: The row's middle's keys.
  ///   - right: The row's right card's keys.
  ///   - side: Which side of the page the rail stands on.
  /// - Returns: The cards.
  static func cards(left: [KeyRowKey], middle: [KeyRowKey], right: [KeyRowKey], side: StageStand.Side) -> Cards {
    let more = right.filter { $0 == .more }
    let keys = left + middle + more
    let starts = stride(from: .zero, to: keys.count, by: RailLayout.columns)
    let lines = starts.map { start in
      Array(keys[start..<min(start + RailLayout.columns, keys.count)])
    }
    let tools = right.filter { $0 != .more }
    return Cards(keys: lines, tools: side == .leading ? tools.reversed() : tools)
  }
}
