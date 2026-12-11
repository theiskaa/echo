import CoreGraphics
import Testing

@testable import EchoMobile

struct StagePinchTests {
  @Test("a pinch follows the fingers from the size it began at, as they spread since it began")
  func follows() {
    let pinch = StagePinch(anchor: .zero, from: 0.5, spread: 1.1, laidOut: 0.25, shown: 0.5, at: .zero)
    #expect(pinch.asked(at: 1.1) == pinch.from)
    #expect(pinch.asked(at: 2.2) > pinch.from)
    #expect(pinch.asked(at: 0.9) < pinch.from)
  }

  @Test("the anchor stays under the fingers at any scale of a picture larger than what shows")
  func anchorStays() {
    let pinch = StagePinch(anchor: CGPoint(x: 0.4, y: 0.6), from: 1, spread: 1, laidOut: 1, shown: 1, at: .zero)
    let picture = CGSize(width: 1000, height: 600)
    let room = CGSize(width: 400, height: 300)
    let at = CGPoint(x: 150, y: 120)
    for scale in [1, 1.5, 3] as [CGFloat] {
      let offset = pinch.offset(scale: scale, picture: picture, room: room, at: at)
      #expect(abs(0.4 * picture.width * scale - offset.x - at.x) < 0.000_001)
      #expect(abs(0.6 * picture.height * scale - offset.y - at.y) < 0.000_001)
    }
  }

  @Test("a picture growing past what shows moves on from where it stood, never jumping, and keeps covering it")
  func growsOnSmoothly() {
    let pinch = StagePinch(anchor: CGPoint(x: 0.3, y: 0.7), from: 1, spread: 1, laidOut: 1, shown: 1, at: .zero)
    let picture = CGSize(width: 400, height: 260)
    let room = CGSize(width: 402, height: 700)
    let at = CGPoint(x: 120, y: 200)
    var last: CGPoint?
    for step in 0...400 {
      let scale = 2 + CGFloat(step) / 100
      let offset = pinch.offset(scale: scale, picture: picture, room: room, at: at)
      let size = CGSize(width: picture.width * scale, height: picture.height * scale)
      #expect(offset.y >= 0 && offset.y <= max(.zero, size.height - room.height))
      if let last {
        #expect(abs(offset.x - last.x) < 6)
        #expect(abs(offset.y - last.y) < 6)
      }
      last = offset
    }
  }

  @Test("a pinch let through after its fingers spread is at once where they say, counted from their landing")
  func countsFromLanding() {
    let pinch = StagePinch(anchor: .zero, from: 0.5, spread: StagePinch.landed, laidOut: 0.25, shown: 0.5, at: .zero)
    #expect(abs(pinch.asked(at: 1.3) - 0.65) < 0.000_001)
    #expect(abs(pinch.asked(at: 2.5) - 1.25) < 0.000_001)
  }
}
