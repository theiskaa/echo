import CoreGraphics

/// What the stage does with the pointer and its scroll view, as the zoom, control and how fingers point stand: zoomed
/// past Fit, while the person controls the Mac, the scrolls are the Mac's and the pointer resting near an edge glides
/// the picture, and in Touch mode one finger still pans the picture here; while watching the scroll view scrolls
/// itself once zoomed. Pure.
nonisolated enum StageRules {
  /// Whether the picture is zoomed past Fit: only once the Mac said its display's shape, as a zoom fits the stage until
  /// then.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - shape: The display's shape, once known.
  /// - Returns: Whether it is.
  static func zoomed(_ zoom: StageZoom, shape: CGSize?) -> Bool {
    zoom != .fit && shape != nil
  }

  /// Whether the scroll view scrolls by itself: once zoomed, but while the person controls the Mac, whose own scrolls
  /// the pointer's and two fingers' are then, only to one finger in Touch mode, the trackpad mode's finger moving its
  /// pointer, and not while the Pencil is down, as that finger is a palm's.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the picture is zoomed past Fit.
  ///   - controlling: Whether the person controls the Mac.
  ///   - mode: How fingers point.
  ///   - pencilDown: Whether the Pencil's tip is down.
  /// - Returns: Whether it does.
  static func scrollsItself(
    zoomed: Bool,
    controlling: Bool,
    mode: TouchMode = .touch,
    pencilDown: Bool = false
  ) -> Bool {
    zoomed && (!controlling || mode == .touch && !pencilDown)
  }

  /// Whether the pointer resting near an edge glides the picture: zoomed, while controlling.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the picture is zoomed past Fit.
  ///   - controlling: Whether the person controls the Mac.
  /// - Returns: Whether it does.
  static func glides(zoomed: Bool, controlling: Bool) -> Bool {
    zoomed && controlling
  }
}
