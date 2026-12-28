import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct RowShortcutRulesTests {
  @Test("a shortcut of more than three characters stands on two lines of its key, its modifiers over its key")
  func longShortcuts() {
    let shown = [
      RowShortcut(id: "a", name: "", modifiers: [.command, .shift], key: .character("4")),
      RowShortcut(id: "b", name: "", modifiers: [.command, .shift, .option, .control], key: .function(12)),
      RowShortcut(id: "c", name: "", modifiers: [.command, .shift], key: .function(5)),
    ].map(RowShortcutRules.shown)
    #expect(shown == [.word("⇧⌘4"), .shortcut(modifiers: "⌃⌥⇧⌘", key: "F12"), .shortcut(modifiers: "⇧⌘", key: "F5")])
  }

  @Test("a shortcut's keys read as macOS writes them, the modifiers in its order")
  func keys() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.command, .shift, .option], key: .delete)
    #expect(RowShortcutRules.keys(trash) == "⌥⇧⌘⌫")
    #expect(RowShortcutRules.keys(RowShortcut(id: "b", name: "", modifiers: .command, key: .left)) == "⌘←")
    #expect(RowShortcutRules.keys(RowShortcut(id: "c", name: "", modifiers: .command, key: .function(5))) == "⌘F5")
    #expect(RowShortcutRules.keys(RowShortcut(id: "d", name: "", modifiers: .command, key: .escape)) == "⌘Esc")
  }

  @Test("a key's symbol is drawn as text on an iPad or iPhone, never as a picture")
  func symbolsAreText() {
    for symbol in RowShortcutRules.keys.map(RowShortcutRules.face) + KeyCharacters.names.values {
      let scalars = Array(symbol.unicodeScalars)
      for (place, scalar) in scalars.enumerated() where scalar.properties.isEmoji && !scalar.isASCII {
        #expect(scalars.dropFirst(place + 1).first == "\u{FE0E}", "\(symbol) would be a picture")
      }
    }
  }

  @Test("a shortcut with no name typed is named after its keys")
  func name() {
    #expect(RowShortcutRules.name(RowShortcut(id: "a", name: "  ", modifiers: .option, key: .right)) == "⌥→")
    #expect(RowShortcutRules.name(RowShortcut(id: "a", name: "Word", modifiers: .option, key: .right)) == "Word")
  }

  @Test("only the named keys and F1 to F19 can be a shortcut's key")
  func valid() {
    #expect(RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: [], key: .function(19))))
    #expect(!RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: .command, key: .paste)))
    #expect(!RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: .command, key: .shift)))
  }

  @Test("a letter, digit or punctuation key can be a shortcut's key, read as macOS writes it")
  func characters() {
    let shortcuts = [
      RowShortcut(id: "a", name: "", modifiers: .command, key: .character("/")),
      RowShortcut(id: "b", name: "", modifiers: .command, key: .character("b")),
      RowShortcut(id: "c", name: "", modifiers: [.shift, .command], key: .character("5")),
    ]
    #expect(shortcuts.allSatisfy(RowShortcutRules.isValid))
    #expect(shortcuts.map(RowShortcutRules.keys) == ["⌘/", "⌘B", "⇧⌘5"])
    #expect(!RowShortcutRules.isValid(RowShortcut(id: "d", name: "", modifiers: .command, key: .character("é"))))
  }

  @Test("a shortcut that would lock the Mac or log out of it can't be kept, and says why")
  func cutOff() {
    let lock = RowShortcut(id: "a", name: "", modifiers: [.control, .command], key: .character("q"))
    let logOut = RowShortcut(id: "b", name: "", modifiers: [.shift, .command], key: .character("q"))
    let logOutNow = RowShortcut(id: "c", name: "", modifiers: [.option, .shift, .command], key: .character("q"))
    #expect(!RowShortcutRules.isValid(lock))
    #expect(!RowShortcutRules.isValid(logOut))
    #expect(!RowShortcutRules.isValid(logOutNow))
    #expect(RowShortcutRules.warning(lock) == .locks)
    #expect(RowShortcutRules.warning(logOutNow) == .logsOut)
    #expect(RowShortcutRules.isValid(RowShortcut(id: "d", name: "", modifiers: .command, key: .character("q"))))
  }

  @Test("⌥⇧⌘⌫ and ⌘F5 carry a line saying what they do without asking, and others none")
  func warnings() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.option, .shift, .command], key: .delete)
    #expect(RowShortcutRules.warning(trash) == .emptiesTrash)
    let voiceOver = RowShortcut(id: "b", name: "", modifiers: .command, key: .function(5))
    #expect(RowShortcutRules.warning(voiceOver) == .voiceOver)
    #expect(RowShortcutRules.warning(RowShortcut(id: "c", name: "", modifiers: .command, key: .delete)) == nil)
  }

  @Test("of every chord of the four modifiers with q, only the three that lock or log out can't be kept")
  func everyChordWithQ() {
    let refused: [Modifiers: RowShortcutRules.Warning] = [
      [.control, .command]: .locks, [.shift, .command]: .logsOut, [.option, .shift, .command]: .logsOut,
    ]
    for bits in 0..<16 {
      let chord = Modifiers(rawValue: UInt8(bits))
      let shortcut = RowShortcut(id: "q", name: "", modifiers: chord, key: .character("q"))
      #expect(RowShortcutRules.isValid(shortcut) == (refused[chord] == nil))
      #expect(RowShortcutRules.warning(shortcut) == refused[chord])
    }
  }
}
