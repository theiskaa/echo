import Testing

@testable import EchoUI

struct PreviewStatesMobileTests {
  @Test("every sample has a name of its own")
  func names() {
    let names = PreviewStates.mobileMains.map(\.name)
    #expect(Set(names).count == names.count)
  }
}
