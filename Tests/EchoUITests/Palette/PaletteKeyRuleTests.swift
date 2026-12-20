import Testing

@testable import EchoUI

struct PaletteKeyRuleTests {
  @Test("the arrows, Esc and ⌘K do the same wherever the keys are, and Tab stays")
  func everywhere() {
    for inField in [true, false] {
      #expect(Self.events(.down, inField: inField) == [.step(1)])
      #expect(Self.events(.up, inField: inField) == [.step(-1)])
      #expect(Self.events(.escape, inField: inField) == [.escape])
      #expect(Self.events(.tab, inField: inField) == [])
      #expect(Self.events(.other, "k", command: true, inField: inField) == [.close])
    }
  }

  @Test("with the list in front Return runs the lit row; in the field the field's own Return does")
  func enter() {
    #expect(Self.events(.enter, inField: false) == [.runChosen])
    #expect(Self.events(.enter, inField: true) == nil)
  }

  @Test("a letter typed with the list in front starts the search with it and gives the field the keys")
  func letterStartsSearch() {
    #expect(Self.events(.other, "s", inField: false, query: "") == [.query("s"), .typing(true)])
    #expect(Self.events(.other, "1", inField: false, query: "s") == [.query("s1"), .typing(true)])
    #expect(Self.events(.other, "s", inField: true) == nil)
  }

  @Test("Delete with the list in front takes the last letter typed, and nothing with nothing typed")
  func delete() {
    #expect(Self.events(.delete, inField: false, query: "sen") == [.query("se"), .typing(true)])
    #expect(Self.events(.delete, inField: false, query: "") == nil)
    #expect(Self.events(.delete, inField: true, query: "sen") == nil)
  }

  @Test("a chord with ⌘, ⌃ or ⌥ other than ⌘K is left to the system, so the menus' keys still work")
  func chords() {
    #expect(Self.events(.other, ",", command: true, inField: false) == nil)
    #expect(Self.events(.other, "k", controlOrOption: true, inField: false) == nil)
    #expect(Self.events(.other, "k", command: true, controlOrOption: true, inField: false) == nil)
    #expect(Self.events(.other, "\u{1}", inField: false) == nil)
  }

  @Test("a held Up or Down moves the lit row on with each repeat, and no other key's repeat does anything")
  func heldArrowsRepeat() {
    for inField in [true, false] {
      #expect(Self.events(.down, inField: inField, repeated: true) == [.step(1)])
      #expect(Self.events(.up, inField: inField, repeated: true) == [.step(-1)])
      #expect(Self.events(.escape, inField: inField, repeated: true) == nil)
      #expect(Self.events(.other, "k", command: true, inField: inField, repeated: true) == nil)
    }
    #expect(Self.events(.enter, inField: false, repeated: true) == nil)
    #expect(Self.events(.delete, inField: false, query: "sen", repeated: true) == nil)
    #expect(Self.events(.other, "s", inField: false, repeated: true) == nil)
  }

  private static func events(
    _ name: PaletteKey.Name,
    _ characters: String = "",
    command: Bool = false,
    controlOrOption: Bool = false,
    inField: Bool,
    query: String = "",
    repeated: Bool = false
  ) -> [PaletteEvent]? {
    let key = PaletteKey(
      name: name,
      characters: characters,
      command: command,
      controlOrOption: controlOrOption,
      repeated: repeated
    )
    return PaletteKeyRule.events(key, inField: inField, query: query)
  }
}
