import Carbon.HIToolbox

/// A menu command's shortcut as a menu writes it, from what Accessibility says of it. Pure.
enum MenuKeys {
  // The signs of keys that type no letter, by the number a menu knows each by.
  private static let signs: [Int: String] = [
    kMenuTabRightGlyph: "⇥",
    kMenuTabLeftGlyph: "⇤",
    kMenuEnterGlyph: "⌤",
    kMenuSpaceGlyph: "Space",
    kMenuDeleteRightGlyph: "⌦",
    kMenuReturnGlyph: "↩",
    kMenuNonmarkingReturnGlyph: "↩",
    kMenuDeleteLeftGlyph: "⌫",
    kMenuEscapeGlyph: "⎋",
    kMenuLeftArrowGlyph: "←",
    kMenuRightArrowGlyph: "→",
    kMenuUpArrowGlyph: "↑",
    kMenuDownArrowGlyph: "↓",
    kMenuPageUpGlyph: "⇞",
    kMenuPageDownGlyph: "⇟",
    kMenuNorthwestArrowGlyph: "↖",
    kMenuSoutheastArrowGlyph: "↘",
  ]

  /// The shortcut, its modifiers in the order menus write them.
  ///
  /// - Parameters:
  ///   - character: The key's character; nil or empty for none.
  ///   - glyph: The number of the key's sign, for one that types no letter; nil or 0 for none.
  ///   - modifiers: The modifiers with ⌘, as bits: 1 for ⇧, 2 for ⌥, 4 for ⌃, and 8 for no ⌘.
  /// - Returns: The shortcut; empty where there is none, or its key has no sign known here.
  static func text(character: String?, glyph: Int?, modifiers: Int) -> String {
    guard let key = glyph.flatMap({ sign($0) }) ?? letter(character) else {
      return ""
    }
    let held = [(4, "⌃"), (2, "⌥"), (1, "⇧")].filter { modifiers & $0.0 != 0 }
      .map(\.1)
    return held.joined() + (modifiers & 8 == 0 ? "⌘" : "") + key
  }

  private static func sign(_ glyph: Int) -> String? {
    let functions = kMenuF1Glyph...kMenuF12Glyph
    return functions.contains(glyph) ? "F\(glyph - kMenuF1Glyph + 1)" : signs[glyph]
  }

  // A character that shows, as its key is marked; nil for one that only means a key, as an arrow's.
  private static func letter(_ character: String?) -> String? {
    guard let scalar = character?.unicodeScalars.first, scalar.value > 0x20, scalar.value != 0x7F,
      scalar.properties.generalCategory != .privateUse
    else {
      return nil
    }
    return character?.uppercased()
  }
}
