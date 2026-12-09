import Testing

@testable import EchoUI

struct MobileMainStateTests {
  @Test("the visit is in sight beside the list, and in one column only while its page is in front")
  func visitInSight() throws {
    var watching = try #require(PreviewStates.mobileMains.first { $0.name == "watching" }?.state)
    watching.front = .page
    #expect(watching.visitInSight(oneColumn: false))
    #expect(watching.visitInSight(oneColumn: true))
    watching.front = .list
    #expect(watching.visitInSight(oneColumn: false))
    #expect(!watching.visitInSight(oneColumn: true))
    let page = try #require(PreviewStates.mobileMains.first { $0.name == "mac" }?.state)
    #expect(!page.visitInSight(oneColumn: false))
  }

  @Test("a message in the picture's place mid-visit keeps the visit in sight")
  func messageMidVisitInSight() throws {
    let locked = try #require(PreviewStates.mobileMains.first { $0.name == "locked" }?.state)
    #expect(locked.stage != .picture)
    #expect(locked.visitInSight(oneColumn: false))
  }
}
