import CoreGraphics
import EchoFront
import Testing

@testable import EchoMobile

struct ZoomLandingTests {
  private let points = CGSize(width: 1512, height: 982)
  // An upright phone's room, the picture fitted at its top, and the whole of it a zoom past Fit has.
  private let fitted = CGRect(x: 0, y: 0, width: 386, height: 386.0 * 982 / 1512)
  private let whole = (frame: CGRect(x: 0, y: 0, width: 386, height: 700), shown: CGSize(width: 386, height: 652))

  // A zoom from Fit about a point of the stage, to 100%.
  private func landing(about at: CGPoint, middle: CGPoint? = nil, coverTop: CGFloat = 0) -> ZoomLanding {
    let laidOut = fitted.width / points.width
    let anchor = CGPoint(x: at.x / fitted.width, y: at.y / fitted.height)
    let pinch = PicturePinch(anchor: anchor, from: laidOut, laidOut: laidOut, shown: laidOut, at: at)
    let layout = StageLayout(
      room: whole.frame.size,
      zoom: 1,
      display: CGSize(width: 3024, height: 1964),
      points: points,
      nativeScale: 3
    )
    return ZoomLanding(
      pinch,
      at: 1,
      stands: whole,
      scroll: layout.scroll,
      picture: fitted.size,
      coverTop: coverTop,
      middle: middle
    )
  }

  @Test("a zoom about a point rests with that point of the picture still under it, whatever covers the stage's top")
  func anchorRestsUnderThePoint() {
    let at = CGPoint(x: 200, y: 60)
    for coverTop in [0, 40] as [CGFloat] {
      let landing = landing(about: at, coverTop: coverTop)
      let picture = CGSize(width: fitted.width * landing.scale, height: fitted.height * landing.scale)
      let under = CGPoint(
        x: landing.frame.minX - landing.offset.x + at.x / fitted.width * picture.width,
        y: landing.frame.minY - landing.offset.y + at.y / fitted.height * picture.height
      )
      #expect(abs(under.x - at.x) < 0.000_001)
      #expect(abs(under.y - at.y) < 0.000_001)
    }
  }

  @Test("a zoom given a middle rests with it in the middle of what shows, not about its anchor")
  func middleRestsInTheMiddle() {
    let middle = CGPoint(x: 0.6, y: 0.4)
    let landing = landing(about: .zero, middle: middle)
    #expect(abs(landing.part.middle.x - middle.x) < 0.001)
    #expect(abs(landing.part.middle.y - middle.y) < 0.001)
  }

  @Test("the way there starts where the picture shows now and ends where it rests, wherever the scroll view stands")
  func settleJoinsNowToRest() {
    let landing = landing(about: CGPoint(x: 200, y: 130))
    let origin = CGPoint(x: 12, y: 30)
    for frame in [fitted, whole.frame, CGRect(x: 20, y: 64, width: 300, height: 500)] {
      let settle = landing.settle(from: 1, showing: origin, in: frame, speed: 0, response: 0.4)
      #expect(frame.minX - settle.fromOffset.x == origin.x)
      #expect(frame.minY - settle.fromOffset.y == origin.y)
      #expect(abs(frame.minX - settle.toOffset.x - (landing.frame.minX - landing.offset.x)) < 0.000_001)
      #expect(abs(frame.minY - settle.toOffset.y - (landing.frame.minY - landing.offset.y)) < 0.000_001)
      #expect(settle.toScale == landing.scale)
    }
  }

  @Test("a landing about a middle moved to a room Echo's keyboard made shorter keeps that middle in its middle")
  func movedKeepsTheMiddle() {
    let middle = CGPoint(x: 0.3, y: 0.56)
    let landing = landing(about: .zero, middle: middle)
    let shorter = (frame: whole.frame, shown: CGSize(width: 386, height: 300))
    let moved = landing.moved(to: shorter, scroll: layout.scroll)
    let fresh = ZoomLanding(
      pinch(about: .zero),
      at: 1,
      stands: shorter,
      scroll: layout.scroll,
      picture: fitted.size,
      coverTop: 0,
      middle: middle
    )
    #expect(moved == fresh)
    #expect(abs(moved.part.middle.y - middle.y) < 0.001)
    #expect(moved.room == shorter.shown)
    #expect(moved.offset.y > landing.offset.y)
  }

  @Test("a landing about the fingers moved to another room stays where it was, kept inside the picture")
  func movedWithoutAMiddleStays() {
    let landing = landing(about: CGPoint(x: 200, y: 130))
    let shorter = (frame: whole.frame, shown: CGSize(width: 386, height: 300))
    let moved = landing.moved(to: shorter, scroll: layout.scroll)
    #expect(moved.offset == landing.offset)
    #expect(moved.middle == nil)
  }

  @Test("a landing keeps a caret below what shows there in sight, moving the least, and moves nothing for one inside")
  func keepingTheCaret() {
    let landing = landing(about: .zero, middle: CGPoint(x: 0.3, y: 0.2))
    let inside = CGRect(x: 0.3, y: 0.2, width: 0.001, height: 0.02)
    #expect(landing.keeping(inside, scroll: layout.scroll, look: .tokens) == landing)
    let below = CGRect(x: 0.3, y: 0.8, width: 0.001, height: 0.02)
    let kept = landing.keeping(below, scroll: layout.scroll, look: .tokens)
    let shown = CGRect(origin: kept.offset, size: kept.room)
    let caret = CGRect(
      x: below.minX * layout.size.width,
      y: below.minY * layout.size.height,
      width: below.width * layout.size.width,
      height: below.height * layout.size.height
    )
    #expect(shown.contains(caret))
    #expect(kept.middle == landing.middle)
  }

  @Test("a landing keeps the caret clear of Echo's keyboard floating over what shows there")
  func keepingTheCaretClearOfAFloatingKeyboard() {
    let landing = landing(about: .zero, middle: CGPoint(x: 0.3, y: 0.5))
    let caret = CGRect(x: 0.3, y: 0.5, width: 0.001, height: 0.02)
    let seen = CGPoint(
      x: caret.midX * layout.size.width - landing.offset.x,
      y: caret.midY * layout.size.height - landing.offset.y
    )
    let floating = CGRect(x: seen.x - 100, y: seen.y - 50, width: 200, height: 100)
    let kept = landing.keeping(caret, scroll: layout.scroll, clearOf: floating, look: .tokens)
    let after = CGRect(
      x: caret.minX * layout.size.width - kept.offset.x,
      y: caret.minY * layout.size.height - kept.offset.y,
      width: caret.width * layout.size.width,
      height: caret.height * layout.size.height
    )
    #expect(!after.intersects(floating))
  }

  // The picture laid out at 100% in the whole room.
  private var layout: StageLayout {
    StageLayout(
      room: whole.frame.size,
      zoom: 1,
      display: CGSize(width: 3024, height: 1964),
      points: points,
      nativeScale: 3
    )
  }

  // A zoom from Fit about a point of the stage.
  private func pinch(about at: CGPoint) -> PicturePinch {
    let laidOut = fitted.width / points.width
    let anchor = CGPoint(x: at.x / fitted.width, y: at.y / fitted.height)
    return PicturePinch(anchor: anchor, from: laidOut, laidOut: laidOut, shown: laidOut, at: at)
  }
}
