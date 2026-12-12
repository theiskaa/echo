import CoreGraphics
import Testing

@testable import EchoMobile

struct TouchModeDefaultTests {
  @Test("a window whose shorter side is 954 points opens in Touch, either way up")
  func roomy() {
    var landscape = TouchModeDefault()
    var portrait = TouchModeDefault()
    #expect(landscape.mode(room: CGSize(width: 1373, height: 954), picked: nil, preferred: nil) == .touch)
    #expect(portrait.mode(room: CGSize(width: 954, height: 1373), picked: nil, preferred: nil) == .touch)
  }

  @Test("a window whose shorter side is 402 points opens in Trackpad")
  func narrow() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: CGSize(width: 402, height: 874), picked: nil, preferred: nil) == .trackpad)
  }

  @Test("a Mac the person set to Trackpad opens in Trackpad in any window, and one set to Touch in Touch")
  func picked() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: CGSize(width: 1373, height: 954), picked: .trackpad, preferred: nil) == .trackpad)
    #expect(rule.mode(room: CGSize(width: 402, height: 874), picked: .touch, preferred: nil) == .touch)
  }

  @Test("a Mac with no pick points as Settings says, in any room")
  func preferred() {
    var trackpad = TouchModeDefault()
    var touch = TouchModeDefault()
    #expect(trackpad.mode(room: CGSize(width: 1373, height: 954), picked: nil, preferred: .trackpad) == .trackpad)
    #expect(touch.mode(room: CGSize(width: 402, height: 874), picked: nil, preferred: .touch) == .touch)
  }

  @Test("with nothing chosen in Settings a Mac with no pick opens in Trackpad on an iPad, a phone and a folded Duo")
  func trackpadUnchosen() {
    for room in [CGSize(width: 1373, height: 954), CGSize(width: 402, height: 874), CGSize(width: 390, height: 844)] {
      var rule = TouchModeDefault()
      #expect(rule.mode(room: room, picked: nil, preferred: TouchMode.preferred(kept: nil)) == .trackpad)
    }
  }

  @Test("the person's pick for a Mac wins over the way Settings says for every Mac")
  func pickWins() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: CGSize(width: 1373, height: 954), picked: .touch, preferred: .trackpad) == .touch)
  }

  @Test("the mode worked out stays for the visit when the window's size changes, until the person picks")
  func keptForTheVisit() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: CGSize(width: 1373, height: 954), picked: nil, preferred: nil) == .touch)
    #expect(rule.mode(room: CGSize(width: 320, height: 500), picked: nil, preferred: nil) == .touch)
    #expect(rule.mode(room: CGSize(width: 320, height: 500), picked: .trackpad, preferred: nil) == .trackpad)
  }
}
