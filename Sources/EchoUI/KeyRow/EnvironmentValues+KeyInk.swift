import SwiftUI

extension EnvironmentValues {
  /// Reads where a key's word or glyph puts its ink at a size (``KeyInk``); unset, nothing is moved.
  @Entry public var keyInk = KeyInkMeasure.none
}
