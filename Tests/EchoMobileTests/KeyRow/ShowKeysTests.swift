import Testing

@testable import EchoMobile

struct ShowKeysTests {
  @Test("Show Keys goes back to When I touch, or with a hardware keyboard attached asks for the row with Always")
  func showShowsTheRow() {
    #expect(ShowKeys.never.toggled(helping: true, hardwareKeyboard: false) == .automatically)
    #expect(ShowKeys.never.toggled(helping: true, hardwareKeyboard: true) == .always)
    #expect(ShowKeys.never.toggled(helping: false, hardwareKeyboard: true) == .always)
    #expect(ShowKeys.automatically.toggled(helping: false, hardwareKeyboard: true) == .always)
  }

  @Test("Hide Keys goes to Never where Automatically would still show the row, and to Automatically elsewhere")
  func hideHidesTheRow() {
    #expect(ShowKeys.automatically.toggled(helping: true, hardwareKeyboard: false) == .never)
    #expect(ShowKeys.always.toggled(helping: true, hardwareKeyboard: false) == .never)
    #expect(ShowKeys.always.toggled(helping: false, hardwareKeyboard: true) == .automatically)
  }
}
