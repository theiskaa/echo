import Testing

@testable import EchoFront

struct MacWordsTests {
  @Test("a Mac found on this network, and a Mac answering with another key, are said alike everywhere")
  func shared() {
    #expect(MacWords.onThisNetwork == "On this network")
    #expect(MacWords.otherKey == "Not the device you paired")
  }
}
