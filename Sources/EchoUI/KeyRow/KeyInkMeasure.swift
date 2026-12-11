import SwiftUI

/// Reads where a key's word or glyph puts its ink at a size, in points (``KeyInk``), as the app reads it from the font.
/// Two are the same where they have the same name, so the window's keys aren't drawn again for a new but equal one.
public struct KeyInkMeasure: Equatable, Sendable {
  /// What it reads by, which two measures are the same by.
  let name: String
  let measure: @Sendable (String, CGFloat) -> KeyInk

  /// Moves nothing: the line's middle stands for the ink's.
  public static let none = KeyInkMeasure(name: "none") { _, size in KeyInk(offset: .zero, height: size) }

  /// Creates the measure.
  ///
  /// - Parameters:
  ///   - name: What it reads by.
  ///   - measure: Reads the ink of a word or glyph at a size.
  public init(name: String, measure: @escaping @Sendable (String, CGFloat) -> KeyInk) {
    self.name = name
    self.measure = measure
  }

  /// The ink of `text` at `size`.
  ///
  /// - Parameters:
  ///   - text: The word or glyph.
  ///   - size: Its size, in points.
  /// - Returns: Where its ink stands.
  public func callAsFunction(_ text: String, _ size: CGFloat) -> KeyInk {
    measure(text, size)
  }

  /// Whether two measures read by the same.
  public static func == (lhs: KeyInkMeasure, rhs: KeyInkMeasure) -> Bool {
    lhs.name == rhs.name
  }
}
