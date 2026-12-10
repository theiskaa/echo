import CoreGraphics

/// Whether two fingers on the picture pinch or scroll, decided once while they stay down: a spread before their middle
/// has travelled is a pinch, which scrolls nothing; travel first is a scroll, and a spread after it doesn't switch the
/// picture's scale. The next two fingers decide again. Pure.
nonisolated struct TwoFingerRule {
  /// What two fingers do.
  enum Kind: Equatable {
    /// They switch the picture's scale.
    case pinch
    /// They scroll the Mac.
    case scroll
  }

  /// How far the fingers spread or close, as a share of their first distance, for a pinch: two fingers scrolling
  /// together drift apart a little, which mustn't switch the scale. A starting value, to be set by feel on the device.
  static let spread: CGFloat = 0.1
  /// How far their middle travels, in points, for a scroll. A starting value, to be set by feel on the device.
  static let travel: CGFloat = 10

  /// What these fingers do, once decided.
  private(set) var kind: Kind?

  /// The fingers spread or closed.
  ///
  /// - Parameter scale: Their distance as a share of the first, as a pinch gives it.
  /// - Returns: What they do, once decided.
  mutating func pinched(_ scale: CGFloat) -> Kind? {
    if kind == nil, abs(scale - 1) >= Self.spread {
      kind = .pinch
    }
    return kind
  }

  /// Their middle moved.
  ///
  /// - Parameter travel: Its travel since they landed, in points.
  /// - Returns: What they do, once decided.
  mutating func moved(_ travel: CGPoint) -> Kind? {
    if kind == nil, hypot(travel.x, travel.y) >= Self.travel {
      kind = .scroll
    }
    return kind
  }

  /// The fingers are decided as `kind` already, unless they were decided before: two that swipe in from the right edge
  /// scroll, and never pinch.
  ///
  /// - Parameter kind: What they do.
  mutating func decide(_ kind: Kind) {
    if self.kind == nil {
      self.kind = kind
    }
  }

  /// The fingers lifted: the next two decide again.
  mutating func lifted() {
    kind = nil
  }
}
