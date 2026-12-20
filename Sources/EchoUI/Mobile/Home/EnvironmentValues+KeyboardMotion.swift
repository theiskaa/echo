import SwiftUI

extension EnvironmentValues {
  /// The animation Echo's own keyboard last moved on, as its notification told, which ``keyboardRoom`` changed on;
  /// nil before it moved, and for a move taken at once. What comes with the keyboard rides it.
  @Entry public var keyboardMotion: Animation?
}
