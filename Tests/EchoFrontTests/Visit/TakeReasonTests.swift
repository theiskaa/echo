import Testing

@testable import EchoFront

struct TakeReasonTests {
  @Test("Echo takes control for what the person asks while watching on an iPad or iPhone, never on a Mac")
  func takes() {
    #expect([Here.mac, .iPad, .iPhone].map(TakeReason.takes) == [false, true, true])
  }
}
