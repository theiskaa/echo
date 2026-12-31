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
    let match = PaletteMatch(row.query)
    #expect(match.rank(row.name) == row.rank)
  }

  @Test("in each rank what was opened lately comes first, the latest before the others, and no better rank is passed")
  func lately() {
    let names = ["Mail", "Safari", "Maps", "Terminal", "Music", "Automator"]
    let lately = ["Automator", "Music", "Maps"]
    let match = PaletteMatch("ma")
    let best = match.best(names) {
      [$0]
    } lately: {
      lately.firstIndex(of: $0)
    }
    #expect(best.map { names[$0.place] } == ["Maps", "Mail", "Automator"])
  }

  @Test("names matching at a word's start come before those matching inside a word, each kept in its listed order")
  func order() {
    let names = ["Show Stats", "Disconnect", "Send Files…", "Settings", "Customize Keys…"]
    let places = { (query: String) in
      let match = PaletteMatch(query)
      return match.best(names) {
        [$0]
      } lately: { _ in
        nil
      }
      .map(\.place)
    }
    #expect(places("s") == [0, 2, 3, 1, 4])
    #expect(places("con") == [1])
    #expect(places("xyz").isEmpty)
  }
}
