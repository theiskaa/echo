import CoreGraphics
import Testing

@testable import EchoMobile

struct LoupeTriggerTests {
  private let landing = CGPoint(x: 300, y: 200)

  @Test("a hold in Touch mode shows the loupe from its press to its lift, over the finger")
  func touch() {
    var loupe = LoupeTrigger()
    #expect(loupe.pressed(at: landing, mode: .touch) == .show(landing))
    #expect(loupe.moved(to: CGPoint(x: 340, y: 210)) == .move(CGPoint(x: 340, y: 210)))
    #expect(loupe.lifted() == .hide)
    #expect(loupe.moved(to: landing) == nil)
    #expect(loupe.lifted() == nil)
  }

  @Test("a hold in Trackpad mode shows none, as its pointer isn't under the finger")
  func trackpad() {
    var loupe = LoupeTrigger()
    #expect(loupe.pressed(at: landing, mode: .trackpad) == nil)
    #expect(loupe.moved(to: landing) == nil)
    #expect(loupe.lifted() == nil)
  }
}
