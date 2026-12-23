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

  @Test("the list is in sight in front one column wide, and beside the page or over a picture with room for both")
  func listInSight() throws {
    var home = try #require(PreviewStates.mobileMains.first { $0.name == "home-open" }?.state)
    #expect(home.listInSight(oneColumn: true))
    #expect(home.listInSight(oneColumn: false))
    home.front = .page
    #expect(!home.listInSight(oneColumn: true))
    #expect(home.listInSight(oneColumn: false))
    home.front = .list
    home.columns = .page
    #expect(home.listInSight(oneColumn: true))
    #expect(!home.listInSight(oneColumn: false))
  }

  @Test("the list is never in sight under the introduction, nor before the paired Macs are read")
  func listCovered() throws {
    let home = try #require(PreviewStates.mobileMains.first { $0.name == "home-open" }?.state)
    var introduced = home
    introduced.introduction = MobileIntroductionState(
      frame: IntroductionFrameState(step: .welcome, mark: .welcome, title: "Welcome", line: "")
    )
    var reading = home
    reading.stage = .ground
    for oneColumn in [true, false] {
      #expect(!introduced.listInSight(oneColumn: oneColumn))
      #expect(!reading.listInSight(oneColumn: oneColumn))
    }
  }

  @Test("a sample's card holds a still while its visit shows a picture, and the icon alone under a message")
  func sampleCardPicture() throws {
    let open = try #require(PreviewStates.mobileMains.first { $0.name == "home-open" }?.state)
    #expect(open.home.openNow?.showsPicture == true)
    let reconnecting = try #require(PreviewStates.mobileMains.first { $0.name == "home-open-reconnecting" }?.state)
    #expect(reconnecting.home.openNow?.showsPicture == true)
    #expect(reconnecting.home.openNow?.isDimmed == true)
    let locked = try #require(PreviewStates.mobileMains.first { $0.name == "home-open-locked" }?.state)
    #expect(locked.home.openNow?.showsPicture == false)
  }

  @Test("a message in the picture's place mid-visit keeps the visit in sight")
  func messageMidVisitInSight() throws {
    let locked = try #require(PreviewStates.mobileMains.first { $0.name == "locked" }?.state)
    #expect(locked.stage != .picture)
    #expect(locked.visitInSight(oneColumn: false))
  }

  @Test("a page has the home to go back to, but the one that says why Echo can't start, and any under the introduction")
  func homeBehind() throws {
    let behind = try ["mac", "code", "cant-reach", "cant-start", "intro-connecting"].map { name in
      try #require(PreviewStates.mobileMains.first { $0.name == name }?.state).hasHomeBehind
    }
    #expect(behind == [true, true, true, false, false])
  }

  @Test("the page has the welcome beside the list, and the list alone has it one column wide or in a low room")
  func welcome() throws {
    let first = try #require(PreviewStates.mobileMains.first { $0.name == "home-empty" }?.state)
    let places = [(true, false), (true, true), (false, true), (false, false)]
    #expect(places.map { first.pageWelcomes(oneColumn: $0.0, lowRoom: $0.1) } == [false, false, false, true])
    #expect(places.map { first.listHome(oneColumn: $0.0, lowRoom: $0.1).empty != nil } == [true, true, true, false])
    #expect(places.map { first.listHome(oneColumn: $0.0, lowRoom: $0.1).waits != nil } == [false, false, false, true])
  }

  @Test("one column wide no row is drawn chosen, as choosing one pushes its page; beside the page the chosen one is")
  func chosenRow() throws {
    let list = try #require(PreviewStates.mobileMains.first { $0.name == "home-few" }?.state)
    #expect(list.chosenRow(oneColumn: true) == nil)
    #expect(list.chosenRow(oneColumn: false) == .mac("Office"))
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

  @Test("Settings, the saving card and the lesson over a controlled picture leave the visit and control in sight")
  func overlapsKeepTheVisit() throws {
    var controlling = try #require(PreviewStates.mobileMains.first { $0.name == "controlling" }?.state)
    controlling.settings = PreviewStates.mobileSettings
    controlling.savingCard = PreviewStates.savingLowPower
    controlling.picture?.trackpadRoom = true
    controlling.picture?.lesson = TrackpadLessonState(
      gesture: .scroll,
      line: "Scroll",
      short: "Scroll",
      note: "Practise",
      skip: "Skip",
      progress: "1 of 4"
    )
    #expect(controlling.visitInSight(oneColumn: true))
    #expect(controlling.controlInSight(oneColumn: false))
    #expect(controlling.deferredEdges(oneColumn: false, fillsScreen: true, foot: .zero) == [.top, .bottom])
    controlling.isOnStage = false
    #expect(!controlling.visitInSight(oneColumn: false))
    #expect(!controlling.controlInSight(oneColumn: false))
  }
}
