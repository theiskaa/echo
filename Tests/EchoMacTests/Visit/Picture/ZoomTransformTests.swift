import CoreGraphics
import Testing

@testable import EchoMac

/// How a zoom under way shows the picture's view as a transform of it as laid out.
struct ZoomTransformTests {
  @Test("a zoom that shows the picture as it is laid out and scrolled moves nothing")
  func asLaidOut() {
    let laidOut = CGSize(width: 2000, height: 1200)
    let scrolled = CGPoint(x: 300, y: 400)
    let room = CGSize(width: 1000, height: 600)
    let transform = ZoomTransform.transform(
      laidOut: laidOut,
      scrolled: scrolled,
      room: room,
      size: laidOut,
      offset: CGPoint(x: 300, y: 1200 - 400 - 600)
    )
    #expect(transform.isIdentity)
  }

  @Test("a place of the picture shows where laying the picture out at that size and scroll would show it")
  func asItWouldLayOut() {
    let laidOut = CGSize(width: 2000, height: 1200)
    let scrolled = CGPoint(x: 300, y: 400)
    let room = CGSize(width: 1000, height: 600)
    let size = CGSize(width: 3000, height: 1800)
    let offset = CGPoint(x: 900, y: 500)
    let transform = ZoomTransform.transform(
      laidOut: laidOut,
      scrolled: scrolled,
      room: room,
      size: size,
      offset: offset
    )
    // A quarter across and a third down the picture, from its top left.
    let place = CGPoint(x: 0.25, y: 1.0 / 3)
    let shown = CGPoint(x: place.x * laidOut.width, y: (1 - place.y) * laidOut.height)
      .applying(transform)
    let inRoom = CGPoint(x: shown.x - scrolled.x, y: scrolled.y + room.height - shown.y)
    #expect(abs(inRoom.x - (place.x * size.width - offset.x)) < 0.0001)
    #expect(abs(inRoom.y - (place.y * size.height - offset.y)) < 0.0001)
  }
}
