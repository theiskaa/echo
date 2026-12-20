import CoreGraphics

extension FocusRead {
  /// The caret to tell: the one read where it lies on the focused element; for one read off the element, as an app
  /// gives for a field focused before it places the caret, an empty rectangle at the screen's corner among them, a
  /// caret at the field's top left, where an empty field's is, or none where what has focus is no field; none where
  /// the app won't say.
  var placedCaret: CGRect? {
    guard let caret, let frame else {
      return caret
    }
    let reach = frame.insetBy(dx: -Self.caretSlack, dy: -Self.caretSlack)
    let touch = caret.insetBy(dx: -1, dy: -1)
    if touch.intersects(reach) {
      return caret
    }
    guard field == .text || field == .secret else {
      return nil
    }
    return CGRect(x: frame.minX, y: frame.minY, width: 1, height: min(frame.height, Self.caretHeight))
  }

  // How far past the element's frame a caret may lie, in points, as a field's inset text may sit on its edge.
  private static let caretSlack: CGFloat = 8
  // The tallest caret made for a field, in points: a line of text, so a tall text area's is at its first line.
  private static let caretHeight: CGFloat = 24
}
