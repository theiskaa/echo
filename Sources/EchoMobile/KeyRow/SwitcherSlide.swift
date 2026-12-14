import CoreGraphics

/// The keys row's Switch Apps held, the Mac's switcher showing: a finger sliding across the pad steps it, one app for
/// each ``step`` across, right on and left back, and the key's lift switches to the app picked. Pure.
nonisolated struct SwitcherSlide: Equatable {
  /// How far a finger slides across for one step.
  static let step: CGFloat = 40

  // How far the stroke under way has slid across since its last step, in points: right is positive.
  private var travel: CGFloat = .zero

  /// A finger on the pad slid: the steps it made, one for each ``step`` across since the last.
  ///
  /// - Parameter across: How far it slid across since it was last told, in points: right is positive.
  /// - Returns: The steps, positive on, negative back.
  mutating func slid(by across: CGFloat) -> Int {
    travel += across
    let share = travel / Self.step
    let steps = Int(share.rounded(.towardZero))
    travel -= CGFloat(steps) * Self.step
    return steps
  }

  /// The stroke on the pad ended: the next starts its count afresh.
  mutating func strokeEnded() {
    travel = .zero
  }
}
