import CoreGraphics
import Testing

@testable import EchoUI

struct StatusBarRuleTests {
  @Test("a visit filling an iPad's screen keeps the status bar, so the bar stands under it as on every page")
  func iPadKeeps() {
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: 24, hidden: false))
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: 20, hidden: false))
  }

  @Test("a visit filling a screen whose top keeps the status bar's room under a camera hides it")
  func cameraHides() {
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: 62, hidden: false))
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: 59, hidden: false))
  }

  @Test("a window beside others, a page with no visit, or a phone held sideways never hides a status bar that shows")
  func otherwiseShows() {
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: false, top: 62, hidden: false))
    #expect(!StatusBarRule.hides(visit: false, fillsScreen: true, top: 62, hidden: false))
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: .zero, hidden: false))
  }

  @Test("a status bar the visit hid stays hidden under a camera and on an open Duo, whose top reads 0 without it")
  func hiddenStays() {
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: 62, hidden: true))
    let hidden = StatusBarRule.hides(visit: true, fillsScreen: true, top: 82, hidden: false)
    #expect(hidden)
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: .zero, hidden: hidden))
  }

  @Test("a status bar the visit hid comes back when the visit leaves the screen or the window stops filling it")
  func hiddenComesBack() {
    #expect(!StatusBarRule.hides(visit: false, fillsScreen: true, top: .zero, hidden: true))
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: false, top: .zero, hidden: true))
  }
}
