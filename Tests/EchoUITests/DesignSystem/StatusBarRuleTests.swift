import CoreGraphics
import Testing

@testable import EchoUI

struct StatusBarRuleTests {
  @Test("a visit filling an iPad's screen keeps the status bar, so the bar stands under it as on every page")
  func iPadKeeps() {
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: 24))
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: 20))
  }

  @Test("a visit filling a screen whose top keeps the status bar's room under a camera hides it")
  func cameraHides() {
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: 62))
    #expect(StatusBarRule.hides(visit: true, fillsScreen: true, top: 59))
  }

  @Test("a window beside others, a page with no visit, or a phone held sideways never hides it")
  func otherwiseShows() {
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: false, top: 62))
    #expect(!StatusBarRule.hides(visit: false, fillsScreen: true, top: 62))
    #expect(!StatusBarRule.hides(visit: true, fillsScreen: true, top: .zero))
  }
}
