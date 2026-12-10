import SwiftUI

/// Where a key's word or glyph puts its ink in the line SwiftUI sets it in, which it centres by the line's box, not by
/// the ink: ⌃ sits high, as a caret does, and "esc" or "more" low, having no letter that rises. The app reads it from
/// the font (``EnvironmentValues/keyInk``); the row sets each face by it.
public struct KeyInk: Equatable, Sendable {
  /// How far down to set the text so its ink's middle is its line's middle; up where negative.
  public var offset: CGFloat
  /// How tall its ink is.
  public var height: CGFloat

  /// Creates the ink.
  public init(offset: CGFloat, height: CGFloat) {
    self.offset = offset
    self.height = height
  }
}
