import Testing

@testable import EchoMac

@MainActor
struct SetupWordsTests {
  @Test("Setup with no other Mac found quotes Share this Mac")
  func noMacs() {
    #expect(SetupWords.noMacsDetail == "Open Echo on the other Mac and turn on Share this Mac.")
  }

  @Test("the title's line counts what is left, and the row counts the Macs, one as one")
  func counts() {
    #expect(SetupWords.left(1) == "One thing left, then it's ready.")
    #expect(SetupWords.left(2) == "Two things left, then it's ready.")
    #expect(SetupWords.found(1) == "1 Mac found")
    #expect(SetupWords.found(3) == "3 Macs found")
  }

  @Test("past three Macs the rest are counted, so the line stays short")
  func manyMacs() {
    let three = ["Studio", "Work", "iMac"]
    #expect(SetupWords.list(three) == three.formatted(.list(type: .and)))
    let many = three + ["2 more"]
    #expect(SetupWords.list(three + ["mini", "Attic"]) == many.formatted(.list(type: .and)))
  }
}
