import Foundation
import Testing

@testable import EchoViewer

struct WakefulnessTests {
  @Test("while the picture can be seen, this Mac and its display stay awake, as a person watching may not touch it")
  func seen() {
    let wakefulness = Wakefulness(pictureVisible: true, rule: .activities)
    #expect(wakefulness.options == [.idleSystemSleepDisabled, .idleDisplaySleepDisabled])
  }

  @Test("a picture that can't be seen lets the display sleep but keeps this Mac awake, so the session lasts")
  func hidden() {
    var wakefulness = Wakefulness(pictureVisible: true, rule: .activities)
    #expect(wakefulness.picture(visible: false) == .idleSystemSleepDisabled)
    #expect(wakefulness.options == .idleSystemSleepDisabled)
    #expect(Wakefulness(pictureVisible: false, rule: .activities).options == .idleSystemSleepDisabled)
  }

  @Test("a picture seen again holds the display again, and a sight that changes nothing changes nothing")
  func seenAgain() {
    var wakefulness = Wakefulness(pictureVisible: false, rule: .activities)
    #expect(wakefulness.picture(visible: false) == nil)
    #expect(wakefulness.picture(visible: true) == [.idleSystemSleepDisabled, .idleDisplaySleepDisabled])
    #expect(wakefulness.picture(visible: true) == nil)
  }

  @Test("under the screen's rule no activity is held, and the screen stays lit only while frames come within its limit")
  func screenRule() {
    let rule = AwakeRule.screen(quietAfter: .seconds(300))
    var wakefulness = Wakefulness(pictureVisible: true, rule: rule)
    #expect(wakefulness.options.isEmpty)
    #expect(wakefulness.picture(visible: false) == nil)
    #expect(rule.screenAwake(pictureVisible: true, sinceFrame: .seconds(300)))
    #expect(!rule.screenAwake(pictureVisible: true, sinceFrame: .seconds(301)))
    #expect(!rule.screenAwake(pictureVisible: true, sinceFrame: nil))
    #expect(!rule.screenAwake(pictureVisible: false, sinceFrame: .seconds(1)))
    let noTime = rule.quiet(after: .zero)
    #expect(!noTime.screenAwake(pictureVisible: true, sinceFrame: .milliseconds(1)))
  }
}
