import CoreGraphics

/// The keys row's Switch Apps held, the Mac's switcher showing: a finger sliding across the pad steps it, one app for
/// each ``step`` across, right on and left back, and the key's lift switches to the app picked once it was a hold, a
/// touch longer than a tap or one a finger slid on the pad during. A tap leaves the switcher showing, as before. Pure.
nonisolated struct SwitcherSlide: Equatable {
  /// How far a finger slides across for one step.
  static let step: CGFloat = 40

  /// When the finger landed on Switch Apps.
  let landed: Duration
  /// Whether a finger has slid on the pad yet, stepping the switcher or not.
  private(set) var slid = false
  // How far the stroke under way has slid across since its last step, in points: right is positive.
  private var travel: CGFloat = .zero

  /// The finger landed on Switch Apps.
  ///
  /// - Parameter landed: When.
  init(landed: Duration) {
    self.landed = landed
  }

  /// A finger on the pad slid: the steps it made, one for each ``step`` across since the last.
  ///
  /// - Parameter across: How far it slid across since it was last told, in points: right is positive.
  /// - Returns: The steps, positive on, negative back.
  mutating func slid(by across: CGFloat) -> Int {
    travel += across
    slid = slid || across != .zero
    let share = travel / Self.step
    let steps = Int(share.rounded(.towardZero))
    travel -= CGFloat(steps) * Self.step
    return steps
  }

  /// The stroke on the pad ended: the next starts its count afresh.
  mutating func strokeEnded() {
    travel = .zero
  }

  /// Whether the key's lift now switches to the app picked: once a finger slid on the pad, or it was held past a tap.
  ///
  /// - Parameter time: When it lifts.
  /// - Returns: Whether it switches.
  func switches(at time: Duration) -> Bool {
    slid || time - landed > StageGesture.holdTime
  }
}
