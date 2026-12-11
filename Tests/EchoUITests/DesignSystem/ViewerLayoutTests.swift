import Testing

@testable import EchoUI

struct ViewerLayoutTests {
  @Test("a bar one column wide as a phone upright or wider shows watch and control as one button beside its menu")
  func modeButton() {
    #expect(ViewerLayout.modeSwitch(width: 375, oneColumn: true) == .button)
    #expect(ViewerLayout.modeSwitch(width: 440, oneColumn: true) == .button)
    #expect(ViewerLayout.modeSwitch(width: 874, oneColumn: true) == .button)
  }

  @Test("a bar one column wide and narrower than any phone upright keeps watch and control in its menu")
  func modesInMenu() {
    #expect(ViewerLayout.modeSwitch(width: 374, oneColumn: true) == .menu)
  }

  @Test("a bar beside the list of Macs keeps watch and control as two segments among the controls")
  func modeSegments() {
    #expect(ViewerLayout.modeSwitch(width: 1180, oneColumn: false) == .segments)
    #expect(ViewerLayout.modeSwitch(width: 374, oneColumn: false) == .segments)
  }
}
