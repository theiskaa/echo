import CoreGraphics
import Testing

@testable import EchoMobile

struct StageRulesTests {
  @Test("the picture is zoomed past Fit only once the display's shape is known")
  func zoomed() {
    #expect(StageRules.zoomed(.zoomed(1), shape: CGSize(width: 1920, height: 1080)))
    #expect(!StageRules.zoomed(.zoomed(1), shape: nil))
    #expect(!StageRules.zoomed(.fit, shape: CGSize(width: 1920, height: 1080)))
  }

  @Test(
    "zoomed, the scroll view scrolls itself while watching, and to two fingers in Touch mode while the pointer glides it"
  )
  func scrollOrGlide() {
    #expect(StageRules.scrollsItself(zoomed: true, controlling: false, mode: .trackpad))
    #expect(StageRules.scrollsItself(zoomed: true, controlling: true, mode: .touch))
    #expect(!StageRules.scrollsItself(zoomed: true, controlling: true, mode: .trackpad))
    #expect(!StageRules.scrollsItself(zoomed: false, controlling: false))
    #expect(StageRules.glides(zoomed: true, controlling: true))
    #expect(!StageRules.glides(zoomed: true, controlling: false))
    #expect(!StageRules.glides(zoomed: false, controlling: true))
  }

  @Test("while the Pencil is down a palm doesn't scroll the picture under it, but while watching the Pencil does")
  func palmScrollsNothing() {
    #expect(!StageRules.scrollsItself(zoomed: true, controlling: true, pencilDown: true))
    #expect(StageRules.scrollsItself(zoomed: true, controlling: false, pencilDown: true))
  }

  @Test("any fingers pan the picture while watching, and two alone while controlling, as one is the Mac's")
  func panFingers() {
    #expect(StageRules.panFingers(controlling: false) == 1...Int.max)
    #expect(StageRules.panFingers(controlling: true) == 2...2)
  }
}
