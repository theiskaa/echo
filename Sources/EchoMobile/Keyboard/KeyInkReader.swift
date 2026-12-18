import CoreText
import EchoUI
import Foundation

/// Reads where a key's word or glyph puts its ink in its line (``KeyInk``), from the system's font at the size the key
/// draws it, on one line, as the row sets every word. Pure.
nonisolated enum KeyInkReader {
  /// The ink of `text` in the system's font at `size`.
  ///
  /// - Parameters:
  ///   - text: The key's word or glyph.
  ///   - size: The font's size, in points.
  /// - Returns: Where its ink stands; none moved where the font can't be read.
  static func of(_ text: String, size: CGFloat) -> KeyInk {
    guard let font = CTFontCreateUIFontForLanguage(.system, size, nil) else {
      return KeyInk(offset: .zero, height: size)
    }
    let ascent = CTFontGetAscent(font)
    let line = ascent + CTFontGetDescent(font) + CTFontGetLeading(font)
    let attributed = NSAttributedString(
      string: text,
      attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]
    )
    let ink = CTLineGetImageBounds(CTLineCreateWithAttributedString(attributed), nil)
    guard !ink.isNull, !ink.isEmpty else {
      return KeyInk(offset: .zero, height: size)
    }
    return KeyInk(offset: line / 2 - (ascent - ink.midY), height: ink.height)
  }
}
