import CoreGraphics
import Testing

@testable import EchoFront

struct PictureScrollTests {
  @Test("a picture larger than what shows scrolls no farther than its edges")
  func larger() {
    let scroll = PictureScroll(size: CGSize(width: 1_000, height: 800), margin: .zero)
    let room = CGSize(width: 400, height: 300)
    #expect(scroll.offset(CGPoint(x: 200, y: 100), room: room) == CGPoint(x: 200, y: 100))
    #expect(scroll.offset(CGPoint(x: -50, y: -10), room: room) == .zero)
    #expect(scroll.offset(CGPoint(x: 900, y: 700), room: room) == CGPoint(x: 600, y: 500))
  }

  @Test("a narrow picture with more room before it than after stays there, wherever it is asked")
  func aside() {
    let size = CGSize(width: 300, height: 300)
    let scroll = PictureScroll(size: size, margin: CGSize(width: 80, height: .zero), trailing: 20)
    for wanted in [-200, 0, 200] {
      #expect(scroll.offset(CGPoint(x: wanted, y: 0), room: CGSize(width: 400, height: 300)).x == -80)
    }
  }

  @Test("a picture narrower than what shows stays centred across, in its margins")
  func narrower() {
    let scroll = PictureScroll(size: CGSize(width: 300, height: 800), margin: CGSize(width: 50, height: .zero))
    let room = CGSize(width: 400, height: 300)
    #expect(scroll.offset(CGPoint(x: 120, y: 40), room: room) == CGPoint(x: -50, y: 40))
    #expect(scroll.offset(CGPoint(x: -200, y: 900), room: room) == CGPoint(x: -50, y: 500))
  }
}
