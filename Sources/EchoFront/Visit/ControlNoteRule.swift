import EchoModel

/// When the control note starts showing over a visit's picture: as control begins on a live picture, the first time in
/// a visit, and each time while the picture has the screen, where the note is the only words left; elsewhere the ring
/// then says it. It shows only while the person controls. Pure; the pane times its note. On iOS, where the bar over the
/// picture always says it, control beginning shows no note, and only ``shows(_:)`` is asked.
package struct ControlNoteRule: Equatable, Sendable {
  // Whether the note has shown in this visit, and whether the visit as last drawn was under control.
  private var seen = false
  private var controlling = false

  /// No visit yet.
  package init() {}

  /// Whether a visit drawn so may show the note: only while control is under way on its picture.
  ///
  /// - Parameter chrome: The visit as its window draws it.
  /// - Returns: Whether it may.
  package static func shows(_ chrome: ViewerChromeState) -> Bool {
    chrome.mode == .controlling && chrome.hasPicture
  }

  /// The visit as its window draws it now: whether the note starts showing now.
  ///
  /// - Parameters:
  ///   - chrome: The visit as drawn.
  ///   - hasScreen: Whether the picture has the screen.
  /// - Returns: Whether it starts.
  package mutating func drawn(_ chrome: ViewerChromeState, hasScreen: Bool) -> Bool {
    let now = Self.shows(chrome)
    defer { controlling = now }
    guard now, !controlling, !seen || hasScreen else {
      return false
    }
    seen = true
    return true
  }

  /// A new visit begins: the note shows again the first time control begins in it.
  package mutating func newVisit() {
    seen = false
    controlling = false
  }

  /// The visit's picture went, as the visit ended: control begins afresh once it draws again.
  package mutating func pictureGone() {
    controlling = false
  }
}
