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

  @Test("a note's words stand beside what is under them in a short room or across a fold down the middle, else over")
  func noteBeside() {
    let down = CGRect(x: 470, y: 0, width: 12, height: 669)
    let across = CGRect(x: 0, y: 470, width: 669, height: 12)
    let locked = PreviewStates.lockedUnlock
    #expect(ViewerLayout.noteBeside(locked, compactHeight: true, divisions: []))
    #expect(ViewerLayout.noteBeside(locked, compactHeight: false, divisions: [down]))
    #expect(!ViewerLayout.noteBeside(locked, compactHeight: false, divisions: [across]))
    #expect(!ViewerLayout.noteBeside(locked, compactHeight: false, divisions: []))
  }

  @Test("only a note with a password field, a code or steps under its words stands them beside it")
  func noteBesideNeedsMore() {
    #expect(ViewerLayout.noteBeside(PreviewStates.mobileCompare, compactHeight: true, divisions: []))
    #expect(ViewerLayout.noteBeside(PreviewStates.mobileLostPairing, compactHeight: true, divisions: []))
    #expect(!ViewerLayout.noteBeside(PreviewStates.ended, compactHeight: true, divisions: []))
    #expect(!ViewerLayout.noteBeside(PreviewStates.connecting, compactHeight: true, divisions: []))
  }

  @Test("a note's words and what stands beside them stand clear of a fold wider than their least gap")
  func besideGap() {
    let wide = CGRect(x: 420, y: 0, width: ViewerLayout.besideLeast * 2, height: 669)
    #expect(ViewerLayout.besideGap(clear: [wide]) == ViewerLayout.besideLeast * 2)
    #expect(ViewerLayout.besideGap(clear: []) == ViewerLayout.besideLeast)
  }

  @Test("a note stands above a fold across its room, and in the whole room where none crosses it")
  func noteRoom() {
    let across = CGRect(x: 0, y: 470, width: 669, height: 12)
    #expect(ViewerLayout.noteRoom(651, clear: [across]) == 470)
    #expect(ViewerLayout.noteRoom(400, clear: [across]) == 400)
    #expect(ViewerLayout.noteRoom(651, clear: []) == 651)
  }
}
