import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

struct JoystickLookTests {
  @Test("an arrowhead stands inside the well and clear of the dot however far the dot leans, on the key and the dial")
  func headsClear() {
    for look in [JoystickLook.key, .dial] {
      let well = CGRect(x: 0, y: 0, width: 100, height: 100)
      let head = look.head(toward: .zero, in: well)
        .boundingRect
      let dotEdge = 50 + look.dot * 100 / 2 + max(look.lean, look.travel) * 100
      #expect(head.maxX < well.maxX)
      #expect(head.minX > dotEdge)
    }
  }

  @Test("the arc beside the arrow going runs between its arrowhead's tip and the well's edge, on the key and the dial")
  func arcBetween() {
    for look in [JoystickLook.key, .dial] {
      let tip = 1.0 / 2 - look.headTip
      #expect(look.arc - look.arcWidth / 2 >= tip)
      #expect(look.arc + look.arcWidth / 2 <= 1.0 / 2)
    }
  }

  @Test("the knob follows the finger the way it went, as far as it went, and stops at the rim")
  func knobFollows() {
    let reach = KeyRowLayout.knobReach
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
    for step in stride(from: CGFloat(0), through: KeyRowLayout.knobReach, by: 0.5) {
      let now = JoystickLook.knob(CGSize(width: step, height: 0)).width
      #expect(now >= last && now - last <= 0.5 / KeyRowLayout.knobReach + 0.001)
      last = now
    }
  }

  @Test("the rim is reached at the knob's reach, after the slide that presses an arrow")
  func edge() {
    #expect(!JoystickLook.atEdge(CGSize(width: KeyRowLayout.knobReach - 0.1, height: 0)))
    #expect(JoystickLook.atEdge(CGSize(width: 0, height: KeyRowLayout.knobReach)))
  }

  @Test("the dot follows the knob along its travel, and stays at the middle under Reduce Motion")
  func following() {
    let look = JoystickLook.key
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

  @Test("under Increase Contrast every arrowhead is drawn at full strength, on the key and the dial")
  func contrasted() {
    for look in [JoystickLook.key, .dial] {
      #expect(look.headInk < 1)
      #expect(look.contrasted.headInk == 1)
    }
  }
}
