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

  @Test("a locked Mac's words stand beside its field on a short room or across a fold down the middle, else over it")
  func unlockBeside() {
    let down = CGRect(x: 470, y: 0, width: 12, height: 669)
    let across = CGRect(x: 0, y: 470, width: 669, height: 12)
    #expect(ViewerLayout.unlockBeside(compactHeight: true, divisions: []))
    #expect(ViewerLayout.unlockBeside(compactHeight: false, divisions: [down]))
    #expect(!ViewerLayout.unlockBeside(compactHeight: false, divisions: [across]))
    #expect(!ViewerLayout.unlockBeside(compactHeight: false, divisions: []))
  }

  @Test("the words and the field beside it stand clear of a fold wider than their least gap")
  func unlockBesideGap() {
    let wide = CGRect(x: 420, y: 0, width: ViewerLayout.unlockBesideLeast * 2, height: 669)
    #expect(ViewerLayout.unlockBesideGap(clear: [wide]) == ViewerLayout.unlockBesideLeast * 2)
    #expect(ViewerLayout.unlockBesideGap(clear: []) == ViewerLayout.unlockBesideLeast)
  }

  @Test("a note stands above a fold across its room, and in the whole room where none crosses it")
  func noteRoom() {
    let across = CGRect(x: 0, y: 470, width: 669, height: 12)
    #expect(ViewerLayout.noteRoom(651, clear: [across]) == 470)
    #expect(ViewerLayout.noteRoom(400, clear: [across]) == 400)
    #expect(ViewerLayout.noteRoom(651, clear: []) == 651)
  }
}
