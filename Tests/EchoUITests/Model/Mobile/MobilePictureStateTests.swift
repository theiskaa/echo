import Testing

@testable import EchoUI

struct MobilePictureStateTests {
  @Test("a switch is felt only as the person's count grows, never as a visit opens or another takes its place")
  func switchFelt() {
    #expect(MobilePictureState.switchFelt(from: 0, to: 1))
    #expect(MobilePictureState.switchFelt(from: 3, to: 4))
    #expect(!MobilePictureState.switchFelt(from: nil, to: 0))
    #expect(!MobilePictureState.switchFelt(from: 1, to: nil))
    #expect(!MobilePictureState.switchFelt(from: 4, to: 0))
    #expect(!MobilePictureState.switchFelt(from: 2, to: 2))
  }
}
