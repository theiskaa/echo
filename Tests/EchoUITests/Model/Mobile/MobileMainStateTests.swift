import SwiftUI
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

  @Test("one column wide no row is drawn chosen, as choosing one pushes its page; beside the page the chosen one is")
  func chosenRow() throws {
    let list = try #require(PreviewStates.mobileMains.first { $0.name == "home-few" }?.state)
    #expect(list.chosenRow(oneColumn: true) == nil)
    #expect(list.chosenRow(oneColumn: false) == .mac("isswork"))
  }

  @Test("control is in sight only while the picture in sight is controlled")
  func controlInSight() throws {
    let watching = try #require(PreviewStates.mobileMains.first { $0.name == "watching" }?.state)
    #expect(!watching.controlInSight(oneColumn: false))
    var controlling = try #require(PreviewStates.mobileMains.first { $0.name == "controlling" }?.state)
    #expect(controlling.controlInSight(oneColumn: false))
    controlling.front = .list
    #expect(!controlling.controlInSight(oneColumn: true))
  }

  @Test("the foot's swipe waits only while the room is a trackpad down to its foot, and the top's while controlling")
  func deferredEdges() throws {
    var controlling = try #require(PreviewStates.mobileMains.first { $0.name == "controlling" }?.state)
    for trackpad in [false, true] {
      controlling.picture?.trackpadRoom = trackpad
      for foot in [CGFloat.zero, 52, 380] {
        let edges = controlling.deferredEdges(oneColumn: false, fillsScreen: true, foot: foot)
        #expect(edges == (trackpad && foot == .zero ? [.top, .bottom] : .top))
        #expect(controlling.deferredEdges(oneColumn: false, fillsScreen: false, foot: foot) == [])
      }
    }
    var watching = try #require(PreviewStates.mobileMains.first { $0.name == "watching" }?.state)
    watching.picture?.trackpadRoom = true
    #expect(watching.deferredEdges(oneColumn: false, fillsScreen: true, foot: .zero) == [])
  }
}
