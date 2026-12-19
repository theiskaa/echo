import CoreGraphics
import Testing

@testable import EchoUI

struct ViewerLayoutTests {
  // The narrowest bar one column wide that shows Watch and Control as one button.
  private let least = ViewerLayout.leastModesBar

  @Test("a bar one column wide as a phone upright or wider shows watch and control as one button beside its menu")
  func modeButton() {
    #expect(ViewerLayout.modeSwitch(width: least, oneColumn: true) == .button)
    #expect(ViewerLayout.modeSwitch(width: least * 2, oneColumn: true) == .button)
  }

  @Test("a bar one column wide and narrower than any phone upright keeps watch and control in its menu")
  func modesInMenu() {
    #expect(ViewerLayout.modeSwitch(width: least - 1, oneColumn: true) == .menu)
  }

  @Test("a bar beside the list of Macs keeps watch and control as two segments among the controls")
  func modeSegments() {
    #expect(ViewerLayout.modeSwitch(width: least * 2, oneColumn: false) == .segments)
    #expect(ViewerLayout.modeSwitch(width: least - 1, oneColumn: false) == .segments)
  }
}
