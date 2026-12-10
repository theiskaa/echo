import CoreGraphics
import Testing

@testable import EchoMobile

struct LoupeTriggerTests {
  private let landing = CGPoint(x: 300, y: 200)

  @Test("a hold where the finger is shows the loupe from its press to its lift, over the finger")
  func shownOverTheFinger() {
    var loupe = LoupeTrigger()
    #expect(loupe.pressed(at: landing) == .show(landing))
    #expect(loupe.moved(to: CGPoint(x: 340, y: 210)) == .move(CGPoint(x: 340, y: 210)))
    #expect(loupe.lifted() == .hide)
    #expect(loupe.moved(to: landing) == nil)
    #expect(loupe.lifted() == nil)
  }
}
