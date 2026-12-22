import Testing

@testable import EchoUI

struct HomeStateBesideTests {
  // The home with no Mac paired and one found nearby.
  private let found = PreviewStates.mobileHomeFound(paired: false).home

  @Test("beside the welcome or a Mac being paired the list only says what it will hold, with nothing to press")
  func waits() {
    let pages: [MobileStageState] = [.welcome, .connecting(PreviewStates.connecting), .message(PreviewStates.ended)]
    for page in pages {
      let home = found.beside(page)
      #expect(home.waits == "Your Macs show here once you pair one.")
      #expect(home.empty == nil)
      #expect(home.nearby.isEmpty && home.nearbyHeading == nil)
      #expect(home.add == nil && !home.addLabelled)
    }
  }

  @Test("beside the page of a Mac found nearby, whose button pairs it, the list has the Macs found, none in blue")
  func foundPage() {
    let home = found.beside(.mac(PreviewStates.mobilePage))
    #expect(home.nearby.map(\.id) == found.nearby.map(\.id))
    #expect(home.nearby.allSatisfy { !$0.isPrimary })
    #expect(home.add == found.add && home.addLabelled)
    #expect(home.empty == nil && home.waits == nil)
  }

  @Test("once a Mac is paired, the list is the same beside the page as alone")
  func paired() {
    let paired = PreviewStates.homeOpen
    #expect(paired.beside(.welcome) == paired)
  }
}
