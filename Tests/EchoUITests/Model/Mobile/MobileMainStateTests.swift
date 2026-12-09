import Testing

@testable import EchoUI

struct MobileMainStateTests {
  @Test("the picture is in sight beside the list, and in one column only while its page is in front")
  func pictureInSight() throws {
    var watching = try #require(PreviewStates.mobileMains.first { $0.name == "watching" }?.state)
    watching.front = .page
    #expect(watching.pictureInSight(oneColumn: false))
    #expect(watching.pictureInSight(oneColumn: true))
    watching.front = .list
    #expect(watching.pictureInSight(oneColumn: false))
    #expect(!watching.pictureInSight(oneColumn: true))
    let page = try #require(PreviewStates.mobileMains.first { $0.name == "mac" }?.state)
    #expect(!page.pictureInSight(oneColumn: false))
  }
}
