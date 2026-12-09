import Testing

@testable import EchoUI

struct MobileSamplesTests {
  @Test("every sample has a name of its own")
  func names() {
    let names = MobileGallery.names
    #expect(Set(names).count == names.count)
  }
}
