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

  @Test("a visit has its page in sight from connecting on, until it ended, and one column wide only in front")
  func visitPageInSight() throws {
    var connecting = try #require(PreviewStates.mobileMains.first { $0.name == "connecting" }?.state)
    connecting.front = .page
    #expect(connecting.visitPageInSight(oneColumn: true))
    #expect(!connecting.visitInSight(oneColumn: true))
    connecting.front = .list
    #expect(!connecting.visitPageInSight(oneColumn: true))
    var ended = connecting
    ended.front = .page
    ended.bar?.leave = nil
    #expect(!ended.visitPageInSight(oneColumn: true))
    for name in ["mac", "watching"] {
      let state = try #require(PreviewStates.mobileMains.first { $0.name == name }?.state)
      #expect(state.visitPageInSight(oneColumn: false) == state.visitInSight(oneColumn: false))
    }
  }

  @Test("the bar names the Mac on every page of a visit but the one that says it connects to it")
  func barNamesMac() throws {
    for (name, names) in ["connecting": false, "code": true, "watching": true, "ended": true] {
      let state = try #require(PreviewStates.mobileMains.first { $0.name == name }?.state)
      #expect(state.barNamesMac == names)
    }
  }

  @Test("the list is in sight in front one column wide, and beside the page or over a picture with room for both")
  func listInSight() throws {
    var home = try #require(PreviewStates.mobileMains.first { $0.name == "home-open" }?.state)
    #expect(home.listInSight(oneColumn: true, columns: home.columns))
    #expect(home.listInSight(oneColumn: false, columns: home.columns))
    home.front = .page
    #expect(!home.listInSight(oneColumn: true, columns: home.columns))
    #expect(home.listInSight(oneColumn: false, columns: home.columns))
    home.front = .list
    home.columns = .page
    #expect(home.listInSight(oneColumn: true, columns: home.columns))
    #expect(!home.listInSight(oneColumn: false, columns: home.columns))
  }

  @Test("a visit's note takes a phone held sideways whole, but no other page does, nor a note gone back from")
  func noteTakesALowWindow() throws {
    var message = try #require(PreviewStates.mobileMains.first { $0.name == "cant-reach" }?.state)
    message.front = .page
    #expect(message.noteTakesWindow(oneColumn: false, lowRoom: true))
    #expect(!message.noteTakesWindow(oneColumn: false, lowRoom: false))
    #expect(!message.noteTakesWindow(oneColumn: true, lowRoom: true))
    let locked = try #require(PreviewStates.mobileMains.first { $0.name == "locked" }?.state)
    #expect(locked.isOnStage && !locked.noteTakesWindow(oneColumn: false, lowRoom: true))
    message.front = .list
    #expect(!message.noteTakesWindow(oneColumn: false, lowRoom: true))
    var page = try #require(PreviewStates.mobileMains.first { $0.name == "mac" }?.state)
    page.front = .page
    #expect(!page.noteTakesWindow(oneColumn: false, lowRoom: true))
  }

  @Test("a list brought back over a note that takes the window shows whatever columns the person left, and goes again")
  func listOverNote() throws {
    var message = try #require(PreviewStates.mobileMains.first { $0.name == "cant-reach" }?.state)
    for left in [MobileColumns.both, .page] {
      message.columns = left
      #expect(message.columnsShown(noteTakesWindow: true, listOverNote: true) == .both)
      #expect(message.columnsShown(noteTakesWindow: true, listOverNote: false) == .page)
      #expect(message.columnsShown(noteTakesWindow: false, listOverNote: true) == left)
    }
    let choices = [
      MobileEvent.main(.open(id: "a")), .main(.select(.add)), .openControlling("a"), .openWatching("a"), .scan(.open),
      .showVisit,
    ]
    #expect(choices.allSatisfy { $0.showsPage })
    #expect(!MobileEvent.openSettings.showsPage)
  }

  @Test("the list is never in sight under the introduction, nor before the paired Macs are read")
  func listCovered() throws {
    let home = try #require(PreviewStates.mobileMains.first { $0.name == "home-open" }?.state)
    var introduced = home
    introduced.introduction = MobileIntroductionState(
      frame: IntroductionFrameState(step: .welcome, title: "Welcome", line: "")
    )
    var reading = home
    reading.stage = .ground
    for oneColumn in [true, false] {
      #expect(!introduced.listInSight(oneColumn: oneColumn, columns: introduced.columns))
      #expect(!reading.listInSight(oneColumn: oneColumn, columns: reading.columns))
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

  @Test("the page has the welcome beside the list, and the list alone has it one column wide")
  func welcome() throws {
    let first = try #require(PreviewStates.mobileMains.first { $0.name == "home-empty" }?.state)
    #expect([true, false].map(first.pageWelcomes) == [false, true])
    #expect([true, false].map { first.listHome(oneColumn: $0).empty != nil } == [true, false])
    #expect([true, false].map { first.listHome(oneColumn: $0).waits != nil } == [false, true])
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

  @Test(
    "the foot's swipe waits only in full screen or while the room is a trackpad to its foot, the top's while controlling"
  )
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
    controlling.picture?.trackpadRoom = false
    controlling.fullScreen = PreviewStates.fullScreenFirst
    #expect(controlling.deferredEdges(oneColumn: false, fillsScreen: true, foot: .zero) == [.top, .bottom])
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
