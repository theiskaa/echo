import Testing

@testable import EchoModel

struct TalkSizeTests {
  @Test("a step past either end of the slider is the size at that end")
  func pastTheEnds() {
    #expect([-1, 0, 2, 4, 9].map(TalkSize.init(step:)) == [.smallest, .smallest, .standard, .largest, .largest])
  }
}
