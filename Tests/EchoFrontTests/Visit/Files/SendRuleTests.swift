import Testing

@testable import EchoFront

struct SendRuleTests {
  @Test("files sent to be saved go only saved, watching or controlling, and control stays as it is")
  func savedGoAsTheyAre() {
    #expect(SendRule.route(.watching, sent: .save) == .save)
    #expect(SendRule.route(.controlling, sent: .save) == .save)
  }

  @Test("files placed go where the person works while they control the Mac, and take control first while watching")
  func placedTakeControlWhileWatching() {
    #expect(SendRule.route(.controlling, sent: .place) == .place)
    #expect(SendRule.route(.watching, sent: .place) == .takeThenPlace)
  }

  @Test(
    "nothing goes before the Mac's picture, while it reconnects, is locked, lets it watch only or lacks Accessibility"
  )
  func refusedWhereNothingGoes() {
    let held: [PaletteStanding] = [.opening, .noPicture, .reconnecting, .locked, .watchOnly, .needsAccessibility]
    for standing in held {
      for sent in SentFiles.allCases {
        #expect(SendRule.route(standing, sent: sent) == .refused)
      }
    }
  }
}
