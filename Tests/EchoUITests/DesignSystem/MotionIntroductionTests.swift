import SwiftUI
import Testing

@testable import EchoUI

struct MotionIntroductionTests {
  // Every hundredth of a second of a move, to well past its end.
  private static let times = stride(from: 0, through: 1, by: 0.01)
  // Under this share of them words are too faint to be read.
  private static let faint = 0.15

  // How far along a fade is.
  private static func faded(at time: Double, after wait: Double = 0, in length: Double) -> Double {
    let ease = UnitCurve.bezier(
      startControlPoint: UnitPoint(x: Motion.ease.0, y: Motion.ease.1),
      endControlPoint: UnitPoint(x: Motion.ease.2, y: Motion.ease.3)
    )
    return ease.value(at: min(1, max(0, (time - wait) / length)))
  }

  // How much of what goes from a page is left, and how much of what comes shows.
  private static func left(at time: Double) -> Double {
    1 - faded(at: time, in: Motion.introductionLeaves)
  }

  private static func shown(at time: Double, after wait: Double) -> Double {
    faded(at: time, after: wait, in: Motion.introductionFades)
  }

  // How far along the spring is.
  private static func moved(at time: Double, after wait: Double = 0) -> Double {
    Motion.introductionSpring.value(target: 1, time: max(0, time - wait))
  }

  @Test("nothing in the introduction bounces")
  func neverBounces() {
    let spring = Motion.introductionSpring
    #expect(spring.bounce == 0)
    let places = stride(from: 0, through: spring.duration * 4, by: 1 / 120)
      .map { spring.value(target: 1, time: $0) }
    #expect(places.allSatisfy { $0 <= 1 })
    #expect(places == places.sorted())
  }

  @Test("old words are too faint to read once new ones aren't, from page to page and where words change in place")
  func leavesFirst() {
    for time in Self.times {
      for wait in [Motion.introductionTurn, Motion.introductionPass, Motion.introductionRoom] {
        #expect(min(Self.left(at: time), Self.shown(at: time, after: wait)) < Self.faint, "\(time) after \(wait)")
      }
      let wait = Motion.introductionSwapWait
      let old = 1 - Self.faded(at: time, in: Motion.introductionSwapOut)
      let new = Self.faded(at: time, after: wait, in: Motion.introductionFades - wait)
      #expect(min(old, new) < Self.faint, "\(time)")
    }
  }

  @Test("the mark is never on a page's words while they can be read, on its way up from the welcome or back down")
  func markIsClear() {
    for room in PreviewStates.introductionRooms {
      func places(isWelcome: Bool) -> IntroductionPlaces {
        let parts = IntroductionParts(isWelcome: isWelcome, hasBack: false, title: 41, line: 22, middle: 200, foot: 104)
        return room.places(for: parts)
      }
      let page = places(isWelcome: false)
      guard let large = places(isWelcome: true).mark, let small = page.mark else {
        continue
      }
      // The foot of what the mark draws, which is less than its square, so far on its way up.
      func foot(at share: Double) -> CGFloat {
        let middle = large.midY + (small.midY - large.midY) * share
        let side = large.height + (small.height - large.height) * share
        return middle + side * EchoLayout.box.height / EchoLayout.square / 2
      }
      for time in Self.times {
        if foot(at: Self.moved(at: time)) > page.title.minY {
          #expect(Self.shown(at: time, after: Motion.introductionPass) < Self.faint, "\(room.size) \(time)")
        }
        if foot(at: 1 - Self.moved(at: time, after: Motion.introductionMarkWait)) > page.title.minY {
          #expect(Self.left(at: time) < Self.faint, "\(room.size) \(time)")
        }
      }
    }
  }

  @Test("a row's words, on one line or two, are seen only while its card's edge is past them, as it comes and goes")
  func rowHasRoom() {
    for (height, words) in [(62.0, 37.0), (86, 38), (86, 54), (72, 44), (88, 64)] {
      for time in Self.times where Self.shown(at: time, after: Motion.introductionRoom) >= Self.faint {
        let rise = Motion.introductionRiseBy * (1 - Self.moved(at: time, after: Motion.introductionRiseWait))
        #expect((height + words) / 2 + rise <= height * Self.moved(at: time), "\(height) \(time)")
      }
      for time in Self.times where 1 - Self.faded(at: time, in: Motion.introductionSwapOut) >= Self.faint {
        #expect((height + words) / 2 <= height * (1 - Self.moved(at: time)), "\(height) \(time)")
      }
    }
  }

  @Test("with Reduce Motion nothing moves to its new place, and is there at once")
  func reduceMotion() {
    #expect(Motion.introductionMove(still: true, after: Motion.introductionMiddle) == nil)
  }
}
