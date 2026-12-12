import SwiftUI
import Testing

@testable import EchoUI

struct SeenAsStateTests {
  @Test("the line ends with the device's name and a full stop, the name alone in the stronger ink")
  func text() {
    let line = SeenAsState(lead: "Your Mac will see this iPhone as", name: "Maya's iPhone", change: "Change")
    let text = line.text(quiet: .secondary, strong: .primary)
    #expect(String(text.characters) == "Your Mac will see this iPhone as Maya's iPhone.")
    let strong = text.runs.filter { $0.foregroundColor == .primary }
    #expect(strong.map { String(text[$0.range].characters) } == ["Maya's iPhone"])
  }
}
