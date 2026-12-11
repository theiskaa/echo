import Testing

@testable import EchoMobile

struct ShowKeysTests {
  @Test("Show Keys, while the row is away, asks for it with Always, from Never too")
  func showAsksForAlways() {
    #expect(ShowKeys.never.toggled(helping: true) == .always)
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
