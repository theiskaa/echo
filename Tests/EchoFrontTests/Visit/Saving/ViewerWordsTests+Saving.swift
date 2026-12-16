import Testing

@testable import EchoFront

extension ViewerWordsTests {
  @Test("the saving card names its switch as Settings does")
  func switchName() {
    #expect(ViewerWords.saveEnergy == "Save Energy")
  }
}
