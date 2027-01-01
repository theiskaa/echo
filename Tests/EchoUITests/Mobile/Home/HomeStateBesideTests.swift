import Testing

@testable import EchoUI

struct HomeStateBesideTests {
  // The home with no Mac paired and one found nearby.
  private let found = PreviewStates.mobileHomeFound(paired: false).home

  @Test("beside the welcome or a Mac being paired the list only says what it will hold, with nothing to press")
  func waits() {
    let pages: [MobileStageState] = [.welcome, .connecting(PreviewStates.connecting), .message(PreviewStates.ended)]
    for page in pages {
      let home = found.beside(page, adding: false)
      #expect(home.waits == "Your devices show here once you pair one.")
      #expect(home.empty == nil)
      #expect(home.nearby.isEmpty && home.nearbyHeading == nil)
      #expect(home.add == nil && !home.addLabelled)
    }
  }

  @Test("beside the page of a Mac found nearby, whose button pairs it, the list has the Macs found, none in blue")
  func foundPage() {
    let home = found.beside(.mac(PreviewStates.mobilePage), adding: false)
    #expect(home.nearby.map(\.id) == found.nearby.map(\.id))
    #expect(home.nearby.allSatisfy { !$0.isPrimary })
    #expect(home.add == found.add && home.addLabelled)
    #expect(home.empty == nil && home.waits == nil)
  }

  @Test("while a Mac is added the page is the one place to do it: the list has the paired Macs alone")
  func adding() {
    let paired = PreviewStates.mobileHomeFound(paired: true).home
    let home = paired.beside(.add(PreviewStates.addMacFound), adding: true)
    #expect(home.last == paired.last && home.macs == paired.macs)
    #expect(home.nearby.isEmpty && home.nearbyHeading == nil)
    #expect(home.add == nil && home.waits == nil)
    #expect(found.beside(.add(PreviewStates.addMacFound), adding: true).waits != nil)
  }

  @Test("beside the visit being opened its card only says where it stands, and has its button beside any other page")
  func opening() {
    let shown = PreviewStates.mobilePairing(PreviewStates.mobileCompare)
    #expect(shown.home.last?.isQuiet == false)
    #expect(shown.home.beside(shown.stage, adding: false).last?.isQuiet == true)
    #expect(shown.home.beside(.mac(PreviewStates.mobilePage), adding: false).last?.isQuiet == false)
  }

  @Test("beside another Mac's code the card keeps its buttons, Watch no longer in blue, and while added offers no more")
  func anotherPairs() {
    let ready = PreviewStates.mobileHomeFound(paired: true).home
    let code = MobileStageState.message(PreviewStates.mobileCompare)
    #expect(ready.last?.isPrimary == true)
    let home = ready.beside(code, adding: false)
    #expect(home.last?.isPrimary == false && home.last?.isQuiet == false)
    #expect(home.nearby == ready.nearby && home.add == ready.add)
    let adding = ready.beside(code, adding: true)
    #expect(adding.nearby.isEmpty && adding.add == nil)
  }

  @Test("the open Mac's card says a tap shows it beside any page but its own visit")
  func openHere() {
    let home = PreviewStates.homeOpen
    #expect(home.beside(.picture, adding: false).openNow?.expands == false)
    #expect(home.beside(.message(PreviewStates.lockedUnlock), adding: false).openNow?.expands == false)
    let aside = home.beside(.mac(PreviewStates.mobilePage), adding: false)
    #expect(aside.openNow?.expands == true)
  }

  @Test("once a Mac is paired, the list beside a Mac's page is the one alone, with nothing in it in blue")
  func paired() {
    let page = MobileStageState.mac(PreviewStates.mobilePage)
    let paired = PreviewStates.mobileHomeFound(paired: true).home
    let quiet = PreviewStates.variant(paired) { $0.last?.isPrimary = false }
    #expect(paired.beside(page, adding: false) == quiet)
    let hidden = PreviewStates.mobileHomeLocalNetworkOff.home
    #expect(hidden.localNetwork?.isPrimary == true)
    #expect(hidden.beside(page, adding: false).localNetwork?.isPrimary == false)
  }
}
