import SwiftUI
import Testing

@testable import EchoUI

struct SeenAsStateTests {
  @Test("the line is the whole sentence, the device's name alone in the stronger ink, where it last stands")
  func text() {
    let line = SeenAsState(sentence: "Your Mac will see this iPhone as iPhone.", name: "iPhone", change: "Change")
    let text = line.text(quiet: .secondary, strong: .primary)
    #expect(String(text.characters) == "Your Mac will see this iPhone as iPhone.")
    let strong = text.runs.filter { $0.foregroundColor == .primary }
    #expect(strong.count == 1)
    #expect(strong.first.map { text[$0.range].endIndex } == text.index(beforeCharacter: text.endIndex))
  }
}
