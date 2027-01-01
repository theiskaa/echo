import CoreGraphics
import Testing

@testable import EchoFront

struct PicturePinchTests {
  @Test("the anchor stays under the fingers at any scale of a picture larger than what shows")
  func anchorStays() {
    let pinch = PicturePinch(anchor: CGPoint(x: 0.4, y: 0.6), from: 1, laidOut: 1, shown: 1, at: .zero)
    let picture = CGSize(width: 1000, height: 600)
    let room = CGSize(width: 400, height: 300)
    let at = CGPoint(x: 150, y: 120)
    for scale in [1, 1.5, 3] as [CGFloat] {
      let offset = pinch.offset(scale: scale, picture: picture, room: room, at: at)
      #expect(abs(0.4 * picture.width * scale - offset.x - at.x) < 0.000_001)
      #expect(abs(0.6 * picture.height * scale - offset.y - at.y) < 0.000_001)
    }
  }

  @Test("a picture growing past what shows moves on from where it stood, never jumping, inside it or covering it")
  func growsOnSmoothly() {
    let pinch = PicturePinch(anchor: CGPoint(x: 0.3, y: 0.7), from: 1, laidOut: 1, shown: 1, at: .zero)
    let picture = CGSize(width: 400, height: 260)
    let room = CGSize(width: 402, height: 700)
    let at = CGPoint(x: 120, y: 200)
    var last: CGPoint?
    for step in 0...400 {
      let scale = 2 + CGFloat(step) / 100
      let offset = pinch.offset(scale: scale, picture: picture, room: room, at: at)
      let size = CGSize(width: picture.width * scale, height: picture.height * scale)
      let past = size.height - room.height
      #expect(offset.y >= min(.zero, past) && offset.y <= max(.zero, past))
      if let last {
        #expect(abs(offset.x - last.x) < 6)
        #expect(abs(offset.y - last.y) < 6)
      }
      last = offset
    }
  }

  @Test("a pinch let through after its fingers spread is at once where they say, counted from their landing")
  func countsFromLanding() {
    let pinch = PicturePinch(anchor: .zero, from: 0.5, laidOut: 0.25, shown: 0.5, at: .zero)
    #expect(abs(pinch.asked(at: 1.3) - 0.65) < 0.000_001)
    #expect(abs(pinch.asked(at: 2.5) - 1.25) < 0.000_001)
  }

  @Test("a picture that stands at the top stays there while shorter than the room, and keeps the anchor once taller")
  func staysAtTop() {
    let pinch = PicturePinch(
      anchor: CGPoint(x: 0.5, y: 0.9),
      from: 1,
      laidOut: 1,
      shown: 1,
      at: CGPoint(x: 200, y: 600),
      atTop: true
    )
    let picture = CGSize(width: 400, height: 250)
    let room = CGRect(x: 0, y: 0, width: 400, height: 700)
    let shorter = pinch.offset(scale: 2, picture: picture, in: room, shown: room.size, coverTop: .zero)
    #expect(shorter.y == 0)
    let taller = pinch.offset(scale: 4, picture: picture, in: room, shown: room.size, coverTop: .zero)
    #expect(taller.y == 300)
  }

  @Test("a picture at Fit past a fold shrinks to its own middle, and one with the whole room keeps its share before it")
  func shrinksWhereItStands() {
    let pinch = PicturePinch(anchor: CGPoint(x: 0.5, y: 0.5), from: 1, laidOut: 1, shown: 1, at: .zero, lead: 0.875)
    let picture = CGSize(width: 300, height: 500)
    let own = CGRect(origin: CGPoint(x: 560, y: 0), size: picture)
    let atFit = pinch.offset(scale: 0.5, picture: picture, in: own, shown: own.size, coverTop: .zero)
    #expect(atFit.x == -75)
    let room = CGRect(x: 0, y: 0, width: 950, height: 500)
    let zoomed = pinch.offset(scale: 0.5, picture: picture, in: room, shown: room.size, coverTop: .zero)
    #expect(zoomed.x == -700)
  }
}
