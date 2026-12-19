import EchoViewer
import Testing

@testable import EchoHost

struct KeptPictureTests {
  @Test("a picture is kept past the viewer's second try, so a viewer whose first try failed still finds it running")
  func keptPastTheSecondTry() {
    #expect(WarmCapture.keptFor > ReconnectRule.every)
  }
}
