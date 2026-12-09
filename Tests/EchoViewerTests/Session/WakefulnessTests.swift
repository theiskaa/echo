import Foundation
import Testing

@testable import EchoViewer

struct WakefulnessTests {
  @Test("while the picture can be seen, this Mac and its display stay awake, as a person watching may not touch it")
  func seen() {
    let wakefulness = Wakefulness(pictureVisible: true)
    #expect(wakefulness.options == [.idleSystemSleepDisabled, .idleDisplaySleepDisabled])
  }

  @Test("a picture that can't be seen lets the display sleep but keeps this Mac awake, so the session lasts")
  func hidden() {
    var wakefulness = Wakefulness(pictureVisible: true)
    #expect(wakefulness.picture(visible: false) == .idleSystemSleepDisabled)
    #expect(wakefulness.options == .idleSystemSleepDisabled)
    #expect(Wakefulness(pictureVisible: false).options == .idleSystemSleepDisabled)
  }

  @Test("a picture seen again holds the display again, and a sight that changes nothing changes nothing")
  func seenAgain() {
    var wakefulness = Wakefulness(pictureVisible: false)
    #expect(wakefulness.picture(visible: false) == nil)
    #expect(wakefulness.picture(visible: true) == [.idleSystemSleepDisabled, .idleDisplaySleepDisabled])
    #expect(wakefulness.picture(visible: true) == nil)
  }

  @Test("the Mac's rule holds today's options")
  func macRule() {
    var wakefulness = Wakefulness(pictureVisible: true, rule: .mac)
    #expect(wakefulness.options == Wakefulness(pictureVisible: true).options)
    #expect(wakefulness.picture(visible: false) == .idleSystemSleepDisabled)
    #expect(!Wakefulness.Rule.mac.screenAwake(pictureVisible: true, sinceFrame: .zero))
  }

  @Test("the screen rule holds none, and says awake only while a frame came within its limit")
  func screenRule() {
    let rule = Wakefulness.Rule.screen(quietAfter: .seconds(300))
    var wakefulness = Wakefulness(pictureVisible: true, rule: rule)
    #expect(wakefulness.options.isEmpty)
    #expect(wakefulness.picture(visible: false) == nil)
    #expect(wakefulness.picture(visible: true) == nil)
    #expect(rule.screenAwake(pictureVisible: true, sinceFrame: .seconds(1)))
    #expect(rule.screenAwake(pictureVisible: true, sinceFrame: .seconds(300)))
    #expect(!rule.screenAwake(pictureVisible: true, sinceFrame: .seconds(301)))
    #expect(!rule.screenAwake(pictureVisible: true, sinceFrame: nil))
    #expect(!rule.screenAwake(pictureVisible: false, sinceFrame: .seconds(1)))
  }
}
