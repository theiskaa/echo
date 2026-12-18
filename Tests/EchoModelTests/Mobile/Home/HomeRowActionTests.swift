import Testing

@testable import EchoModel

struct HomeRowActionTests {
  @Test("a Mac being opened ends its row where a paired Mac's info button stands, and a Mac to pair does not")
  func endsInSlot() {
    #expect(HomeRowAction.busy.endsInSlot)
    #expect(HomeRowAction.open.endsInSlot)
    #expect(HomeRowAction.page.endsInSlot)
    #expect(!HomeRowAction.pair("Pair", opens: true).endsInSlot)
    #expect(!HomeRowAction.busy.hasInfo)
  }
}
