import Testing

@testable import EchoFront

struct PaletteMatchTests {
  private static let ranks: [(name: String, query: String, rank: PaletteMatch.Rank?)] = [
    ("Send Files…", "", .wordStart),
    ("Send Files…", "send", .wordStart),
    ("Send Files…", "fil", .wordStart),
    ("Send Files…", "SEND f", .wordStart),
    ("Send Files…", "iles", .anywhere),
    ("Bring What Studio Copied", "copied", .wordStart),
    ("Bring What Studio Copied", "udio", .anywhere),
    ("Actual Size", "size", .wordStart),
    ("Actual Size", "fit", nil),
    ("Show Café Display", "cafe", .wordStart),
    ("Show Café Display", "ＤＩＳ", .wordStart),
    ("Settings", "xyz", nil),
  ]

  @Test("a query ranks a name by where it matches, ignoring case, accents and width", arguments: ranks)
  func rank(row: (name: String, query: String, rank: PaletteMatch.Rank?)) {
    #expect(PaletteMatch.rank(row.name, row.query) == row.rank)
  }

  @Test("names matching at a word's start come before those matching inside a word, each kept in its listed order")
  func order() {
    let names = ["Show Stats", "Disconnect", "Send Files…", "Settings", "Customize Keys…"]
    #expect(PaletteMatch.order(names, "s") == [0, 2, 3, 1, 4])
    #expect(PaletteMatch.order(names, "con") == [1])
    #expect(PaletteMatch.order(names, "xyz").isEmpty)
  }
}
