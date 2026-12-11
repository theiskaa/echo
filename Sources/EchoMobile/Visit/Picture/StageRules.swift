import CoreGraphics
import EchoUI

/// What the stage does with the pointer and its scroll view, as the picture's scale, control and how fingers point
/// stand: at 100%, while the person controls the Mac, the scrolls are the Mac's and the pointer resting near an edge
/// glides the picture, and in Touch mode one finger still pans the picture here; while watching the scroll view scrolls
/// itself at 100%. A pinch out goes to 100%, and in to Fit. Pure.
nonisolated enum StageRules {
  // How far a pinch goes before it switches: past this share of its start, out or in.
  private static let pinchSwitch: CGFloat = 1.25

  /// Whether the picture is at 100%: only once the Mac said its display's shape, as 100% fits the stage until then.
  ///
  /// - Parameters:
  ///   - scale: Fit or 100%.
  ///   - shape: The display's shape, once known.
  /// - Returns: Whether it is.
  static func atActualSize(_ scale: ViewerScale, shape: CGSize?) -> Bool {
    scale == .actual && shape != nil
  }

  /// Whether the scroll view scrolls by itself: at 100%, but while the person controls the Mac, whose own scrolls the
  /// pointer's and two fingers' are then, only to one finger in Touch mode, the trackpad mode's finger moving its
  /// pointer, and not while the Pencil is down, as that finger is a palm's.
  ///
  /// - Parameters:
  ///   - actual: Whether the picture is at 100%.
  ///   - controlling: Whether the person controls the Mac.
  ///   - mode: How fingers point.
  ///   - pencilDown: Whether the Pencil's tip is down.
  /// - Returns: Whether it does.
  static func scrollsItself(
    actual: Bool,
    controlling: Bool,
    mode: TouchMode = .touch,
    pencilDown: Bool = false
  ) -> Bool {
    actual && (!controlling || mode == .touch && !pencilDown)
  }

  /// Whether the pointer resting near an edge glides the picture: at 100% while controlling.
  ///
  /// - Parameters:
  ///   - actual: Whether the picture is at 100%.
  ///   - controlling: Whether the person controls the Mac.
  /// - Returns: Whether it does.
  static func glides(actual: Bool, controlling: Bool) -> Bool {
    actual && controlling
  }

  /// The scale a pinch asks for, once it has gone far enough: 100% out, Fit in.
  ///
  /// - Parameter pinch: How far the pinch has gone, as a share of its start.
  /// - Returns: The scale; nil until it has gone far enough either way.
  static func scale(pinched pinch: CGFloat) -> ViewerScale? {
    if pinch >= pinchSwitch {
      return .actual
    }
    return pinch <= 1 / pinchSwitch ? .fit : nil
  }
}
