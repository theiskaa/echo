import CoreGraphics
import EchoFront
import Testing

@testable import EchoMobile

struct WindowZoomTests {
  private static let display = CGSize(width: 1500, height: 1000)
  private static let fit: CGFloat = 0.25

  @Test("the picture zooms until all of the window shows, across or down, whichever comes first")
  func fills() {
    let room = CGSize(width: 400, height: 600)
    let half = CGRect(x: 0, y: 0, width: 0.5, height: 0.5)
    #expect(WindowZoom.onto(half, of: Self.display, fit: Self.fit) { _ in room } == .zoomed(400 / 750))
    let tall = CGRect(x: 0, y: 0, width: 0.1, height: 1)
    #expect(WindowZoom.onto(tall, of: Self.display, fit: Self.fit) { _ in room } == .zoomed(0.6))
  }

  @Test("a small window is zoomed no further than 75%, and one about as large as its display shows at Fit")
  func ends() {
    let room = CGSize(width: 400, height: 600)
    let small = CGRect(x: 0.5, y: 0.5, width: 0.01, height: 0.01)
    #expect(WindowZoom.onto(small, of: Self.display, fit: Self.fit) { _ in room } == .zoomed(0.75))
    for share in [1, 0.97] {
      let whole = CGRect(x: 0, y: 0, width: share, height: share)
      #expect(
        WindowZoom.onto(whole, of: Self.display, fit: 0.4) { _ in CGSize(width: 600, height: 400) } == .fit
      )
    }
  }

  @Test("a display all of which shows large enough to read is told from one too small to")
  func reads() {
    #expect(WindowZoom.reads(Self.display) { _ in CGSize(width: 1050, height: 700) })
    #expect(!WindowZoom.reads(Self.display) { _ in CGSize(width: 400, height: 600) })
  }

  @Test("where less zoom leaves less room, as over the trackpad, all of the window still shows")
  func roomShrinks() {
    let window = CGRect(x: 0, y: 0, width: 0.6, height: 0.5)
    let room = { (zoom: CGFloat) in CGSize(width: 400, height: 200 + 100 * zoom) }
    let zoom = WindowZoom.onto(window, of: Self.display, fit: Self.fit, room: room)
      .value(fit: Self.fit)
    #expect(zoom * 500 <= room(zoom).height + 0.5)
    #expect(zoom * 900 <= 400)
    #expect(zoom > 0.44)
  }

  @Test("a window the picture went to shows in the middle of its room, or off it by the display's edge")
  func landsInTheMiddle() {
    let shown = CGSize(width: 400, height: 600)
    let picture = CGSize(width: 1500, height: 1000)
    let inside = CGRect(x: 0.4, y: 0.3, width: 0.2, height: 0.4)
    #expect(WindowZoom.lands(inside, picture: picture, shown: shown).midX == 200)
    #expect(WindowZoom.lands(inside, picture: picture, shown: shown).midY == 300)
    let corner = CGRect(x: 0, y: 0, width: 0.2, height: 0.4)
    #expect(WindowZoom.lands(corner, picture: picture, shown: shown).origin == .zero)
  }
}
