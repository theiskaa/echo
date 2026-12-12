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
      let dotEdge = 50 + look.dot * 100 / 2 + look.lean * 100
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
