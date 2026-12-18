import Testing

@testable import EchoModel

struct StringUnbrokenTests {
  @Test("a name held whole has no space a line breaks at, and the same letters between its words")
  func unbroken() {
    let held = "Old MacBook Air".unbroken
    #expect(!held.contains(" "))
    #expect(held.split(separator: "\u{00A0}") == ["Old", "MacBook", "Air"])
    #expect("471 905".unbroken == "471\u{00A0}905")
    #expect("Office".unbroken == "Office")
  }

  @Test("a sentence holds a name as it is on a Mac, and whole on an iPhone or iPad")
  func inSentence() {
    #if os(macOS)
      #expect("MacBook Pro".inSentence == "MacBook Pro")
    #else
      #expect("MacBook Pro".inSentence == "MacBook\u{00A0}Pro")
    #endif
  }

  @Test("an address may break after each of its dots and nowhere else, and keeps its letters")
  func breakingAtDots() {
    let address = "studio.example.ts.net".breakingAtDots
    #expect(address.split(separator: "\u{200B}") == ["studio.", "example.", "ts.", "net"])
    #expect(address.replacingOccurrences(of: "\u{200B}", with: "") == "studio.example.ts.net")
  }
}
