import EchoUI

/// Full screen as the person has it, as they chose in Settings › Full Screen, and whether they were told how it works.
nonisolated struct FullScreenChoice: Equatable, Sendable {
  /// What a finger slid in from the leading side brings.
  private(set) var leading: FullScreenBrings
  /// What one from the trailing side brings.
  private(set) var trailing: FullScreenBrings
  /// When what came goes away.
  var goes = FullScreenGoes.touch
  /// What moves the picture.
  var moves = FullScreenMoves.edge
  /// Whether a handle stands at each side, for what it brings.
  var handles = true
  /// Whether a Mac opens in full screen.
  var opensFull = false
  /// Whether the person was told how it works, and said they got it.
  var taught = false

  /// Creates the choice. Two sides never bring the same: where they would, both bring what they do until the person
  /// chooses.
  ///
  /// - Parameters:
  ///   - leading: What the leading side brings.
  ///   - trailing: What the trailing side brings.
  init(leading: FullScreenBrings = .keys, trailing: FullScreenBrings = .tools) {
    self.leading = leading == trailing ? .keys : leading
    self.trailing = leading == trailing ? .tools : trailing
  }

  /// Whether a side does what never shows there, as the keyboard and a talk, so only the note names it.
  var bringsUnseen: Bool {
    [leading, trailing].contains { $0 == .keyboard || $0 == .talk }
  }

  /// What a side brings.
  ///
  /// - Parameter side: Which.
  subscript(side: StageStand.Side) -> FullScreenBrings {
    switch side {
    case .leading: leading
    case .trailing: trailing
    }
  }

  /// Has a side bring something else. What the other side brought already the two trade, so one side always brings the
  /// way out of full screen, and never both are the Mac's.
  ///
  /// - Parameters:
  ///   - brings: What it brings from now on.
  ///   - side: Which side.
  mutating func set(_ brings: FullScreenBrings, at side: StageStand.Side) {
    let was = self[side]
    switch side {
    case .leading:
      trailing = trailing == brings ? was : trailing
      leading = brings
    case .trailing:
      leading = leading == brings ? was : leading
      trailing = brings
    }
  }

  /// The side that brings something; nil where neither does.
  ///
  /// - Parameter brings: What.
  /// - Returns: The side.
  func side(of brings: FullScreenBrings) -> StageStand.Side? {
    leading == brings ? .leading : trailing == brings ? .trailing : nil
  }
}
