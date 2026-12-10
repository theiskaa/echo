import SwiftUI

extension EnvironmentValues {
  /// Reads where a key's word or glyph puts its ink at a size, in points (``KeyInk``); unset, nothing is moved.
  @Entry public var keyInk: @Sendable (String, CGFloat) -> KeyInk = { _, size in KeyInk(offset: .zero, height: size) }
}
