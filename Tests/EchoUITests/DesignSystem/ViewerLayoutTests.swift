import CoreGraphics
import Testing

@testable import EchoUI

struct ViewerLayoutTests {
  // The narrowest bar one column wide that shows Watch and Control as one button.
  private let least = ViewerLayout.leastModesBar

  @Test("a bar one column wide as a phone upright or wider shows watch and control as one button beside its menu")
  func modeButton() {
    #expect(ViewerLayout.modeSwitch(width: least, oneColumn: true, at: .large) == .button)
    #expect(ViewerLayout.modeSwitch(width: least * 2, oneColumn: true, at: .large) == .button)
  }

  @Test("a bar one column wide and narrower than any phone upright keeps watch and control in its menu")
  func modesInMenu() {
    #expect(ViewerLayout.modeSwitch(width: least - 1, oneColumn: true, at: .large) == .menu)
  }

  @Test("in larger text a bar too narrow for three buttons and the state's words keeps watch and control in its menu")
  func modesInMenuInLargerText() {
    let large = ViewerLayout.leastModesBarLarge
    #expect(ViewerLayout.modeSwitch(width: large - 1, oneColumn: true, at: .xLarge) == .menu)
    #expect(ViewerLayout.modeSwitch(width: large - 1, oneColumn: true, at: .large) == .button)
    #expect(ViewerLayout.modeSwitch(width: large, oneColumn: true, at: .accessibility5) == .button)
  }

  @Test("a bar beside the list of Macs keeps watch and control as two segments before its menu")
  func modeSegments() {
    #expect(ViewerLayout.modeSwitch(width: least * 2, oneColumn: false, at: .large) == .segments)
    #expect(ViewerLayout.modeSwitch(width: least - 1, oneColumn: false, at: .large) == .segments)
  }

  @Test("words stand beside what is under them in a short, wide room or across a fold down the middle, else over")
  func noteBeside() {
    let down = CGRect(x: 328, y: 0, width: 12, height: 669)
    let across = CGRect(x: 0, y: 470, width: 669, height: 12)
    let locked = PreviewStates.lockedUnlock
    #expect(stands(locked, low: true, width: 667))
    #expect(!stands(locked, low: true, width: 550))
    #expect(stands(locked, low: true, oneColumn: true, width: 568))
    #expect(stands(locked, low: false, width: 667, divisions: [down]))
    #expect(!stands(locked, low: false, width: 667, divisions: [across]))
    #expect(!stands(locked, low: false, width: 667))
    // The page beside the list on a window folded between them, whose edge the fold's margins reach over.
    let edge = CGRect(x: -20, y: 0, width: 40, height: 669)
    #expect(!stands(locked, low: false, width: 475, divisions: [edge]))
  }

  private func stands(
    _ note: ViewerMessage,
    low: Bool,
    oneColumn: Bool = false,
    width: CGFloat,
    divisions: [CGRect] = []
  ) -> Bool {
    ViewerLayout.noteBeside(note, compactHeight: low, oneColumn: oneColumn, width: width, divisions: divisions)
  }

  @Test("only a password page in a short room and a code in the largest text leave their figure out")
  func figureGivesWay() {
    let short = ViewerLayout.unlockFigureRoom - 1
    #expect(!ViewerLayout.noteShowsFigure(PreviewStates.lockedUnlock, height: short, largeText: false))
    #expect(ViewerLayout.noteShowsFigure(PreviewStates.lockedUnlock, height: short + 1, largeText: false))
    #expect(!ViewerLayout.noteShowsFigure(PreviewStates.mobileCompare, height: short + 1, largeText: true))
    #expect(ViewerLayout.noteShowsFigure(PreviewStates.mobileCompare, height: short, largeText: false))
    #expect(ViewerLayout.noteShowsFigure(PreviewStates.cantReach, height: short, largeText: true))
  }

  @Test("only a note with a password field, a code or steps under its words stands them beside it")
  func noteBesideNeedsMore() {
    #expect(stands(PreviewStates.mobileCompare, low: true, width: 667))
    #expect(stands(PreviewStates.mobileLostPairing, low: true, width: 667))
    #expect(!stands(PreviewStates.ended, low: true, width: 667))
    #expect(!stands(PreviewStates.connecting, low: true, width: 667))
  }

  @Test("what has no place of its own stands past a fold with the room for it, and in the middle else")
  func pastFold() {
    let fold = CGRect(x: 447.5, y: 0, width: 40, height: 600)
    #expect(ViewerLayout.pastFold([fold], width: 935) == 487.5)
    #expect(ViewerLayout.pastFold([], width: 935) == .zero)
    #expect(ViewerLayout.pastFold([CGRect(x: 120, y: 0, width: 40, height: 600)], width: 280) == .zero)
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
