import CoreGraphics

/// Where the zoom to type aims while the Mac names no caret, as in an app whose fields it can't read: a box a one-line
/// field's size about the place the person last clicked, once typing starts soon after that click, as the keyboard
/// comes or a key goes, and for as long as they type there, until they click again. A caret the Mac names always comes
/// first. Pure.
nonisolated struct ClickAim {
  /// How long after a click typing may start and still be taken as typing where it clicked: time to bring the keyboard
  /// and begin. A starting value, not measured.
  static let within = Duration.seconds(10)
  /// The box's size, in the Mac's points: a one-line message field's, so the zoom shows some of the field each side of
  /// the place clicked.
  static let field = CGSize(width: 240, height: 32)

  // The place last clicked, as shares of the display, and when.
  private var click: (place: CGPoint, at: Duration)?
  // Whether typing started soon enough after it.
  private var aimed = false

  /// The person clicked `place` at `now`: typing is taken as being there only once it starts.
  ///
  /// - Parameters:
  ///   - place: Where, as shares of the display.
  ///   - now: When, on the clock ``typed(at:)`` is told by.
  mutating func clicked(_ place: CGPoint, at now: Duration) {
    click = (place, now)
    aimed = false
  }

  /// Typing started or goes on at `now`: as the keyboard came or a key went.
  ///
  /// - Parameter now: When, on the clock ``clicked(_:at:)`` was told by.
  mutating func typed(at now: Duration) {
    guard let click, !aimed else {
      return
    }
    aimed = now - click.at <= Self.within
  }

  /// The place clicked is forgotten, as the display or the visit changed.
  mutating func forget() {
    click = nil
    aimed = false
  }

  /// The box to aim at, as shares of the display, kept inside it; nil unless typing started soon after the last
  /// click.
  ///
  /// - Parameter display: The display's size in the Mac's points; nil while unknown.
  /// - Returns: The box.
  func box(on display: CGSize?) -> CGRect? {
    guard aimed, let click, let display, display.width > 0, display.height > 0 else {
      return nil
    }
    let width = min(Self.field.width / display.width, 1)
    let height = min(Self.field.height / display.height, 1)
    return CGRect(
      x: min(max(click.place.x - width / 2, 0), 1 - width),
      y: min(max(click.place.y - height / 2, 0), 1 - height),
      width: width,
      height: height
    )
  }
}
