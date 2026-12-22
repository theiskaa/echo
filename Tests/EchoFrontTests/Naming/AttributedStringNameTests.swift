import Foundation
import Testing

@testable import EchoFront

struct AttributedStringNameTests {
  @Test(
    "a name goes into a sentence as it is written, never read as a link or as bold",
    arguments: ["*My* Mac", "www.a.com", "A\u{FFFC}"]
  )
  func nameAsWritten(name: String) throws {
    let placed = AttributedString(localized: "On \(AttributedString.namePlace), open **Settings**.")
    let sentence = placed.naming(name)
    #expect(String(sentence.characters) == "On \(name), open Settings.")
    #expect(sentence.runs.allSatisfy { $0.link == nil })
    let settings = try #require(sentence.range(of: "Settings"))
    #expect(sentence[settings].inlinePresentationIntent == .stronglyEmphasized)
  }

  @Test("a name in a bold place is bold")
  func nameInBold() throws {
    let placed = AttributedString(localized: "Click beside **\(AttributedString.namePlace)**.")
    let sentence = placed.naming("iPhone")
    let name = try #require(sentence.range(of: "iPhone"))
    #expect(sentence[name].inlinePresentationIntent == .stronglyEmphasized)
  }
}
