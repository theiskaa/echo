import CoreGraphics
import EchoFront

/// What the stage does with the pointer and its scroll view, as the zoom, control and how fingers point stand: zoomed
/// past Fit, while the person controls the Mac, the scrolls are the Mac's and the pointer resting near an edge glides
/// the picture, and in Touch mode two fingers still pan the picture here; while watching the scroll view scrolls
/// itself once zoomed. Pure.
nonisolated enum StageRules {
  /// Whether the picture is zoomed past Fit: only once the Mac said its display's shape, as a zoom fits the stage until
  /// then.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - shape: The display's shape, once known.
  /// - Returns: Whether it is.
  static func zoomed(_ zoom: PictureZoom, shape: CGSize?) -> Bool {
    zoom != .fit && shape != nil
  }

  /// Whether the scroll view scrolls by itself: once zoomed, but while the person controls the Mac, whose own scrolls
  /// the pointer's and one finger's are then, only to two fingers in Touch mode, the trackpad mode's finger moving its
  /// pointer, and not while the Pencil is down, as a finger is then a palm's.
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

  /// How many fingers pan the zoomed picture: any while watching, and while controlling two alone, as one finger
  /// slides on the Mac in Touch mode and moves the pointer in Trackpad mode.
  ///
  /// - Parameter controlling: Whether the person controls the Mac.
  /// - Returns: The fewest and the most.
  static func panFingers(controlling: Bool) -> ClosedRange<Int> {
    controlling ? 2...2 : 1...Int.max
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
