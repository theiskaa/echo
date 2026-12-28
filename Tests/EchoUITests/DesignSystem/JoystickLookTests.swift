import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

struct JoystickLookTests {
  @Test("an arrowhead's line stands inside the edge and clear of the dot however far it goes, on the key and the dial")
  func headsClear() {
    let well = CGRect(x: 0, y: 0, width: 100, height: 100)
    for look in [JoystickLook.key, .dial] {
      let head = look.head(toward: .zero, in: well)
        .strokedPath(look.line(side: 100))
        .boundingRect
      let dotEdge = 50 + look.dot * 100 / 2 + max(look.lean, look.travel) * 100
      #expect(head.maxX < well.maxX)
      #expect(head.minX > dotEdge)
    }
  }

  @Test("an arrowhead's line is thick enough to leave no hole in it, on the key and the dial")
  func headsSolid() {
    for look in [JoystickLook.key, .dial] {
      let slope = hypot(look.headWidth / 2, look.headDepth)
      let inradius = look.headWidth * look.headDepth / (look.headWidth + 2 * slope)
      #expect(look.headLine / 2 >= inradius)
    }
  }

  @Test("the ring round the key's arrowheads and the end of the dial's lit side stand past their tips")
  func ringAndSideClear() {
    let ring = 1.0 / 2 - JoystickLook.ringInset - JoystickLook.ringLine
    #expect(1.0 / 2 - JoystickLook.key.headTip + JoystickLook.key.headLine / 2 < ring)
    #expect(1.0 / 2 - JoystickLook.dial.headTip + JoystickLook.dial.headLine / 2 < JoystickLook.sideTo)
    #expect(JoystickLook.sideTo < 1.0 / 2)
  }

  @Test("the side lit fills its own quarter from under the knob to the rim, and none of its neighbours'")
  func sideInItsQuarter() {
    let lit = ArrowSide(toward: .zero)
      .path(in: CGRect(x: 0, y: 0, width: 100, height: 100))
    #expect(JoystickLook.sideFrom < JoystickLook.dial.dot / 2)
    #expect(lit.contains(CGPoint(x: 50 + JoystickLook.sideFrom * 100 + 1, y: 50)))
    #expect(lit.contains(CGPoint(x: 50 + JoystickLook.sideTo * 100 - 1, y: 50)))
    for way in [-1.0, 1.0] {
      let past = Angle.degrees(46 * way)
      #expect(!lit.contains(CGPoint(x: 50 + cos(past.radians) * 40, y: 50 + sin(past.radians) * 40)))
      let within = Angle.degrees(40 * way)
      #expect(lit.contains(CGPoint(x: 50 + cos(within.radians) * 40, y: 50 + sin(within.radians) * 40)))
    }
  }

  @Test("the knob follows the finger the way it went, as far as it went, and stops at the rim")
  func knobFollows() {
    let reach = KeyRowLayout.stickReach
    #expect(JoystickLook.knob(.zero) == .zero)
    let half = JoystickLook.knob(CGSize(width: reach / 2, height: 0))
    #expect(abs(half.width - 0.5) < 0.001 && half.height == 0)
    let past = JoystickLook.knob(CGSize(width: 0, height: -reach * 3))
    #expect(abs(past.height + 1) < 0.001 && past.width == 0)
    let diagonal = JoystickLook.knob(CGSize(width: reach, height: reach))
    #expect(abs(hypot(diagonal.width, diagonal.height) - 1) < 0.001)
  }

  @Test("the knob moves without a jump: a finger a little farther moves it a little farther")
  func knobSmooth() {
    var last = CGFloat.zero
    for step in stride(from: CGFloat(0), through: KeyRowLayout.stickReach, by: 0.5) {
      let now = JoystickLook.knob(CGSize(width: step, height: 0)).width
      #expect(now >= last && now - last <= 0.5 / KeyRowLayout.stickReach + 0.001)
      last = now
    }
  }

  @Test("the dot follows the knob along its travel, and stays at the middle under Reduce Motion")
  func following() {
    let look = JoystickLook.dial
    let right = look.following(CGSize(width: 1, height: 0), side: 100)
    #expect(abs(right.width - look.travel * 100) < 0.001)
    #expect(look.following(CGSize(width: 1, height: 0), side: 100, moves: false) == .zero)
  }

  @Test("the dot leans toward the arrow going and rests at the middle while none is")
  func leaning() {
    let look = JoystickLook.dial
    let right = look.leaning(toward: .zero, side: 100)
    let up = look.leaning(toward: .radians(-.pi / 2), side: 100)
    #expect(abs(right.width - look.lean * 100) < 0.001)
    #expect(abs(right.height) < 0.001)
    #expect(up.height < 0)
    #expect(look.leaning(toward: nil, side: 100) == .zero)
  }

  @Test("under Reduce Motion the dot stays at the middle while an arrow goes")
  func stillUnderReduceMotion() {
    #expect(JoystickLook.dial.leaning(toward: .zero, side: 100, moves: false) == .zero)
  }
}
