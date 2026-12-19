import EchoUI

/// How strongly a finger's marks show on the pad, of their ink: the flat fill of its press, the crisp ring round it,
/// and the trail a moving finger leaves; in light or dark, and each stronger where Increase Contrast asks.
nonisolated struct ContactStrength: Equatable {
  /// The press's fill.
  let fill: Double
  /// The ring round the press.
  let ring: Double
  /// The trail behind a moving finger.
  let trail: Double

  /// The strengths for a pad as it shows.
  ///
  /// - Parameters:
  ///   - dark: Whether the pad is dark.
  ///   - strong: Whether Increase Contrast asks for stronger marks.
  init(dark: Bool, strong: Bool) {
    let light = strong ? Colors.contactLightStrong : Colors.contactLight
    let darker = strong ? Colors.contactDarkStrong : Colors.contactDark
    let picked = dark ? darker : light
    fill = picked.fill
    ring = picked.ring
    trail = picked.trail
  }
}
