import CoreGraphics

/// Where the zoom to type aims while the Mac names no caret, as in an app whose fields it can't read: the place the
/// person last clicked, and a box a short field's size about it, once typing starts soon after that click, as the
/// keyboard comes or a key goes, and for as long as they type there, until they click again, focus moves on from
/// where they typed, or they put the keyboard away. A caret the Mac names always comes first, and forgets it. Pure.
package struct ClickAim {
  /// How long after a click typing may start and still be taken as typing where it clicked: time to bring the keyboard
  /// and begin. A starting value, not measured.
  package static let within = Duration.seconds(10)
  /// The box's size, in the Mac's points: a short one-line field's, so the zoom shows some of the field each side of
  /// the place clicked, and all of it on a phone at twice the Mac's size.
  package static let field = CGSize(width: 160, height: 32)

  // The place last clicked, as shares of the display, and when.
  private var click: (place: CGPoint, at: Duration)?
  // Whether typing started soon enough after it.
  private var aimed = false
  /// Whether a window was opened and the person did nothing on the Mac since: focus newly placed on the Mac is then the
  /// window's own doing, and says nothing of what they are about to type.
  package private(set) var openedWindow = false

  /// Creates the aim before anything was clicked.
  package init() {}

  /// The person clicked `place` at `now`: typing is taken as being there only once it starts.
  ///
  /// - Parameters:
  ///   - place: Where, as shares of the display.
  ///   - now: When, on the clock ``typed(at:)`` is told by.
  package mutating func clicked(_ place: CGPoint, at now: Duration) {
    click = (place, now)
    aimed = false
    openedWindow = false
  }

  /// The person opened a window: what they clicked before is forgotten.
  package mutating func windowOpened() {
    forget()
    openedWindow = true
  }

  /// The person did something else there, as pressed a shortcut or opened an app: focus moves by that from now on.
  package mutating func acted() {
    openedWindow = false
  }

  /// Typing started or goes on at `now`: as the keyboard came or a key went.
  ///
  /// - Parameter now: When, on the clock ``clicked(_:at:)`` was told by.
  package mutating func typed(at now: Duration) {
    openedWindow = false
    guard let click, !aimed else {
      return
    }
    aimed = now - click.at <= Self.within
  }

  /// The place clicked is forgotten, as the display or the visit changed, the Mac named a caret, or the person put
  /// the keyboard away.
  package mutating func forget() {
    click = nil
    aimed = false
  }

  /// Focus was newly placed on the Mac: typed at, the place clicked is forgotten, as focus moved on from it, as by
  /// Tab; not yet typed at, it stays, as the click itself newly places focus.
  package mutating func focusMoved() {
    if aimed {
      forget()
    }
  }

  /// The place clicked, as shares of the display, once typing started soon after it; nil otherwise.
  package var place: CGPoint? {
    aimed ? click?.place : nil
  }

  /// The box to aim at, as shares of the display: about the place clicked, cut to the display, so the place is always
  /// in it; nil unless typing started soon after the last click.
  ///
  /// - Parameter display: The display's size in the Mac's points; nil while unknown.
  /// - Returns: The box.
  package func box(on display: CGSize?) -> CGRect? {
    guard let place, let display, display.width > 0, display.height > 0 else {
      return nil
    }
    let width = Self.field.width / display.width
    let height = Self.field.height / display.height
    let box = CGRect(x: place.x - width / 2, y: place.y - height / 2, width: width, height: height)
    return box.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
  }
}
