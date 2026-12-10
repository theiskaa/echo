import CoreText
import EchoUI
import Foundation

/// Reads where a key's word or glyph puts its ink in its line (``KeyInk``), from the system's font at the size the key
/// draws it, a word with a space breaking there as the row's narrow keys break it, as "page" over "up". Pure.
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
    let lines = text.split(separator: " ")
    var top = CGFloat.infinity
    var bottom = -CGFloat.infinity
    for (index, words) in lines.enumerated() {
      let attributed = NSAttributedString(
        string: String(words),
        attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]
      )
      let ink = CTLineGetImageBounds(CTLineCreateWithAttributedString(attributed), nil)
      guard !ink.isNull, !ink.isEmpty else {
        continue
      }
      let baseline = ascent + CGFloat(index) * line
      top = min(top, baseline - ink.maxY)
      bottom = max(bottom, baseline - ink.minY)
    }
    guard top < bottom else {
      return KeyInk(offset: .zero, height: size)
    }
    return KeyInk(offset: CGFloat(lines.count) * line / 2 - (top + bottom) / 2, height: bottom - top)
  }
}
