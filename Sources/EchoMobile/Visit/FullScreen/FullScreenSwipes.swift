import EchoUI

/// What a finger slid in from each side of the picture does in full screen, as the stage takes it: nil where a finger
/// there is the Mac's, as everywhere on the ordinary page.
nonisolated struct FullScreenSwipes: Equatable, Sendable {
  /// What a side takes.
  enum Side: Equatable, Sendable {
    /// What it brings follows the finger, in while it is out of sight, and out while it stands there.
    case slides(isOut: Bool)
    /// It does something as a finger that came far enough lifts.
    case acts
  }

  /// The leading side.
  var leading: Side?
  /// The trailing side.
  var trailing: Side?

  /// A side.
  ///
  /// - Parameter side: Which.
  subscript(side: StageStand.Side) -> Side? {
    get {
      switch side {
      case .leading: leading
      case .trailing: trailing
      }
    }
    set {
      switch side {
      case .leading: leading = newValue
      case .trailing: trailing = newValue
      }
    }
  }
}
