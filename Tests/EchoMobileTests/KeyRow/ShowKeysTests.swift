import Testing

@testable import EchoMobile

struct ShowKeysTests {
  @Test("Show Keys goes back to When I touch where that shows the row, and asks for it with Always elsewhere")
  func showShowsTheRow() {
    #expect(ShowKeys.never.toggled(helping: true) == .automatically)
    #expect(ShowKeys.never.toggled(helping: false) == .always)
    #expect(ShowKeys.automatically.toggled(helping: false) == .always)
  }

  @Test("Hide Keys goes to Never where Automatically would still show the row, and to Automatically elsewhere")
  func hideHidesTheRow() {
    #expect(ShowKeys.automatically.toggled(helping: true) == .never)
    #expect(ShowKeys.always.toggled(helping: true) == .never)
    #expect(ShowKeys.always.toggled(helping: false) == .automatically)
  }
}
