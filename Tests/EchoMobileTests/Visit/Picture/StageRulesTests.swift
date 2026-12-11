import CoreGraphics
import Testing

@testable import EchoMobile

struct StageRulesTests {
  @Test("the picture is at 100% only once the display's shape is known")
  func actualSize() {
    #expect(StageRules.atActualSize(.actual, shape: CGSize(width: 1920, height: 1080)))
    #expect(!StageRules.atActualSize(.actual, shape: nil))
    #expect(!StageRules.atActualSize(.fit, shape: CGSize(width: 1920, height: 1080)))
  }

  @Test(
    "at 100% the scroll view scrolls itself while watching, and to one finger in Touch mode while the pointer glides it"
  )
  func scrollOrGlide() {
    #expect(StageRules.scrollsItself(actual: true, controlling: false, mode: .trackpad))
    #expect(StageRules.scrollsItself(actual: true, controlling: true, mode: .touch))
    #expect(!StageRules.scrollsItself(actual: true, controlling: true, mode: .trackpad))
    #expect(!StageRules.scrollsItself(actual: false, controlling: false))
    #expect(StageRules.glides(actual: true, controlling: true))
    #expect(!StageRules.glides(actual: true, controlling: false))
    #expect(!StageRules.glides(actual: false, controlling: true))
  }

  @Test("while the Pencil is down a palm doesn't scroll the picture under it, but while watching the Pencil does")
  func palmScrollsNothing() {
    #expect(!StageRules.scrollsItself(actual: true, controlling: true, pencilDown: true))
    #expect(StageRules.scrollsItself(actual: true, controlling: false, pencilDown: true))
  }

  @Test("a pinch out a quarter past its start goes to 100%, in as far goes to Fit, and less does nothing")
  func pinch() {
    #expect(StageRules.scale(pinched: 1.3) == .actual)
    #expect(StageRules.scale(pinched: 0.7) == .fit)
    #expect(StageRules.scale(pinched: 1.1) == nil)
    #expect(StageRules.scale(pinched: 0.9) == nil)
  }
}
