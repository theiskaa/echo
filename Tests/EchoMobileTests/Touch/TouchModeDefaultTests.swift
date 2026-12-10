import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct TouchModeDefaultTests {
  @Test("a window whose shorter side is 954 points opens in Touch, either way up")
  func roomy() {
    var landscape = TouchModeDefault()
    var portrait = TouchModeDefault()
    #expect(landscape.mode(window: CGSize(width: 1373, height: 954), picked: nil) == .touch)
    #expect(portrait.mode(window: CGSize(width: 954, height: 1373), picked: nil) == .touch)
  }

  @Test("a window whose shorter side is 402 points opens in Trackpad")
  func narrow() {
    var rule = TouchModeDefault()
    #expect(rule.mode(window: CGSize(width: 402, height: 874), picked: nil) == .trackpad)
  }

  @Test("a Mac the person set to Trackpad opens in Trackpad in any window, and one set to Touch in Touch")
  func picked() {
    var rule = TouchModeDefault()
    #expect(rule.mode(window: CGSize(width: 1373, height: 954), picked: .trackpad) == .trackpad)
    #expect(rule.mode(window: CGSize(width: 402, height: 874), picked: .touch) == .touch)
  }

  @Test("the mode worked out stays for the visit when the window's size changes, until the person picks")
  func keptForTheVisit() {
    var rule = TouchModeDefault()
    #expect(rule.mode(window: CGSize(width: 1373, height: 954), picked: nil) == .touch)
    #expect(rule.mode(window: CGSize(width: 320, height: 500), picked: nil) == .touch)
    #expect(rule.mode(window: CGSize(width: 320, height: 500), picked: .trackpad) == .trackpad)
  }
}
