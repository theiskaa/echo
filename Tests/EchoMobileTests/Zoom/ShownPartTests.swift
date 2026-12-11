import CoreGraphics
import Testing

@testable import EchoMobile

struct ShownPartTests {
  private let room = CGSize(width: 402, height: 600)
  private let picture = CGSize(width: 1512, height: 982)

  @Test("what shows is clamped to the display")
  func clamped() {
    let past = ShownPart(offset: CGPoint(x: 1300, y: -50), room: room, picture: picture)
    #expect(past.rect.maxX == 1)
    #expect(past.rect.minY == 0)
    let small = ShownPart(offset: CGPoint(x: -20, y: -20), room: room, picture: CGSize(width: 300, height: 200))
    #expect(small.rect == CGRect(x: 0, y: 0, width: 1, height: 1))
  }

  @Test("an offset gives back its middle")
  func middle() {
    let middle = CGPoint(x: 0.4, y: 0.5)
    let offset = ShownPart.offset(middle: middle, room: room, picture: picture)
    let shown = ShownPart(offset: offset, room: room, picture: picture)
    #expect(abs(shown.middle.x - middle.x) < 0.000_001)
    #expect(abs(shown.middle.y - middle.y) < 0.000_001)
  }

  @Test("the middle survives a turn")
  func turn() {
    let middle = CGPoint(x: 0.4, y: 0.5)
    let turned = CGSize(width: room.height, height: room.width)
    let offset = ShownPart.offset(middle: middle, room: turned, picture: picture)
    let shown = ShownPart(offset: offset, room: turned, picture: picture)
    #expect(abs(shown.middle.x - middle.x) < 0.000_001)
    #expect(abs(shown.middle.y - middle.y) < 0.000_001)
  }
}
