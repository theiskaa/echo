import Testing

@testable import EchoFront

struct SendRuleTests {
  @Test("files sent to be saved to a Mac that keeps them just go, watching or controlling, and control stays as it is")
  func savedGoAsTheyAre() {
    #expect(SendRule.route(.watching, sent: .save, keeps: true) == .save)
    #expect(SendRule.route(.controlling, sent: .save, keeps: true) == .save)
  }

  @Test("files placed go where the person works while they control the Mac")
  func placedWhileControlling() {
    #expect(SendRule.route(.controlling, sent: .place, keeps: true) == .place)
    #expect(SendRule.route(.controlling, sent: .save, keeps: false) == .place)
    #expect(SendRule.route(.controlling, sent: .save, keeps: nil) == .place)
  }

  @Test(
    "while watching, files that would be placed take control first, as does Save on a Mac that keeps none or not yet"
  )
  func takenWhileWatching() {
    #expect(SendRule.route(.watching, sent: .place, keeps: true) == .takeThenPlace)
    #expect(SendRule.route(.watching, sent: .save, keeps: false) == .takeThenPlace)
    #expect(SendRule.route(.watching, sent: .save, keeps: nil) == .takeThenPlace)
  }

  @Test(
    "nothing goes while the Mac lets this device in, reconnects, is locked, lets it watch only or lacks Accessibility"
  )
  func refusedWhereNothingGoes() {
    let held: [PaletteStanding] = [.opening, .reconnecting, .locked, .watchOnly, .needsAccessibility]
    for standing in held {
      for sent in SentFiles.allCases {
        #expect(SendRule.route(standing, sent: sent, keeps: true) == .refused)
      }
    }
  }
}
