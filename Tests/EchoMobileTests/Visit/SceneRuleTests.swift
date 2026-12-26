import Foundation
import SwiftUI
import Testing

@testable import EchoMobile

struct SceneRuleTests {
  @Test("a minute inactive with a visit under way stops the picture, then pauses the visit as the background does")
  func inactiveForAMinute() {
    var rule = SceneRule()
    #expect(rule.enter(.inactive, at: .zero, visitUnderWay: true) == [.stopDrawing, .startWait])
    #expect(rule.waitEnded(at: .seconds(60), visitUnderWay: true) == [.pause])
    #expect(rule.leftAt == .seconds(60))
    #expect(rule.enter(.active, at: .seconds(70), visitUnderWay: true) == [.draw, .resume])
  }

  @Test("back at 59 seconds the wait stops and the picture draws again, the visit carrying on as it was")
  func backBeforeTheMinute() {
    var rule = SceneRule()
    _ = rule.enter(.inactive, at: .zero, visitUnderWay: true)
    #expect(rule.enter(.active, at: .seconds(59), visitUnderWay: true) == [.cancelWait, .draw])
    #expect(rule.waitEnded(at: .seconds(60), visitUnderWay: true).isEmpty)
    #expect(rule.leftAt == nil)
  }

  @Test("the background puts the stage away and pauses the visit; back within two minutes it carries on")
  func backSoon() {
    var rule = SceneRule()
    _ = rule.enter(.inactive, at: .zero, visitUnderWay: true)
    #expect(rule.enter(.background, at: .seconds(1), visitUnderWay: true) == [.cancelWait, .away, .pause])
    #expect(rule.enter(.inactive, at: .seconds(120), visitUnderWay: true) == [.back])
    #expect(rule.enter(.active, at: .seconds(121), visitUnderWay: true) == [.draw, .resume])
  }

  @Test("back after more than two minutes, and up to fifteen, the visit carries on to watch, told how long it was")
  func backAfterAWhile() {
    for away in [Duration.seconds(121), .seconds(900)] {
      var rule = SceneRule()
      _ = rule.enter(.background, at: .zero, visitUnderWay: true)
      #expect(rule.enter(.active, at: away, visitUnderWay: true) == [.back, .draw, .resumeWatching(away: away)])
    }
  }

  @Test("back from the background after more than fifteen minutes ends the visit, and the Mac's page shows")
  func backLate() {
    var rule = SceneRule()
    _ = rule.enter(.background, at: .zero, visitUnderWay: true)
    #expect(rule.enter(.active, at: .seconds(901), visitUnderWay: true) == [.back, .draw, .end])
  }

  @Test("inactive, background, inactive and active in one turn pause the visit and carry it on, in that order")
  func allAtOnce() {
    var rule = SceneRule()
    let steps =
      rule.enter(.inactive, at: .zero, visitUnderWay: true)
      + rule.enter(.background, at: .zero, visitUnderWay: true)
      + rule.enter(.inactive, at: .zero, visitUnderWay: true)
      + rule.enter(.active, at: .zero, visitUnderWay: true)
    #expect(steps == [.stopDrawing, .startWait, .cancelWait, .away, .pause, .back, .draw, .resume])
  }

  @Test("with no visit under way nothing waits, pauses or carries on: the stage only goes away and comes back")
  func noVisit() {
    var rule = SceneRule()
    #expect(rule.enter(.inactive, at: .zero, visitUnderWay: false) == [.stopDrawing])
    #expect(rule.enter(.background, at: .zero, visitUnderWay: false) == [.away])
    #expect(rule.enter(.active, at: .seconds(1), visitUnderWay: false) == [.back, .draw])
  }

  @Test("a scene made again after iOS ended Echo dials the Mac only within fifteen minutes of leaving")
  func relaunch() {
    let left = Date(timeIntervalSinceReferenceDate: 1000)
    #expect(SceneRule.dials(leftAt: left, now: left.addingTimeInterval(899)))
    #expect(!SceneRule.dials(leftAt: left, now: left.addingTimeInterval(901)))
    #expect(!SceneRule.dials(leftAt: left, now: left.addingTimeInterval(-1)))
  }
}
