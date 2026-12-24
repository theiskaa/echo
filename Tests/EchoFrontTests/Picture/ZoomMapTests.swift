import CoreGraphics
import EchoModel
import Testing

@testable import EchoFront

struct ZoomMapTests {
  @Test("the map shows while zoomed past Fit, and goes at Fit and while Echo's keyboard is up")
  func shows() {
    #expect(ZoomMap.shows(zoomed: true, typing: false))
    #expect(!ZoomMap.shows(zoomed: false, typing: false))
    #expect(!ZoomMap.shows(zoomed: true, typing: true))
  }

  @Test("where the map comes only as the view moves it is away at rest, and one asked for while typing stays")
  func showsWhileMoving() {
    #expect(ZoomMap.shows(zoomed: true, typing: false, moving: true))
    #expect(!ZoomMap.shows(zoomed: true, typing: false, moving: false))
    #expect(!ZoomMap.shows(zoomed: false, typing: false, moving: true))
    #expect(!ZoomMap.shows(zoomed: true, typing: true, moving: true))
    #expect(ZoomMap.shows(zoomed: true, typing: true, asked: true, moving: false))
  }

  @Test("while Echo's keyboard is up the map shows only when asked for, Show Map offered until then")
  func askedWhileTyping() {
    #expect(ZoomMap.shows(zoomed: true, typing: true, asked: true))
    #expect(ZoomMap.offers(zoomed: true, typing: true, asked: false))
    #expect(!ZoomMap.offers(zoomed: true, typing: true, asked: true))
    #expect(!ZoomMap.offers(zoomed: true, typing: false, asked: false))
    #expect(!ZoomMap.offers(zoomed: false, typing: true, asked: false))
  }

  @Test("Back to Last Click is offered while zoomed with Echo's keyboard up, once a click is known")
  func backOffered() {
    #expect(ZoomMap.offersBack(zoomed: true, typing: true, clicked: true))
    #expect(!ZoomMap.offersBack(zoomed: true, typing: true, clicked: false))
    #expect(!ZoomMap.offersBack(zoomed: true, typing: false, clicked: true))
    #expect(!ZoomMap.offersBack(zoomed: false, typing: true, clicked: true))
  }

  @Test("the map takes the display's shape, as large as fits its room")
  func size() {
    let look = PictureLook.sample
    let wide = ZoomMap.size(CGSize(width: 2880, height: 1800), look: look)
    #expect(wide.width == look.map.width)
    #expect(abs(wide.height - look.map.width * 0.625) < 0.0001)
    let tall = ZoomMap.size(CGSize(width: 1080, height: 1920), look: look)
    #expect(tall.height == look.map.height)
    #expect(tall.width < look.map.width)
    #expect(ZoomMap.size(.zero, look: look) == .zero)
  }

  @Test("the part that shows is outlined where it is on the display")
  func part() {
    let map = CGSize(width: 80, height: 50)
    let part = ZoomMap.part(CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.5), in: map)
    #expect(part == CGRect(x: 20, y: 25, width: 40, height: 25))
  }

  @Test("a drag in the map moves the view to the place under the finger, kept on the display")
  func place() {
    let map = CGSize(width: 80, height: 50)
    #expect(ZoomMap.place(CGPoint(x: 20, y: 25), in: map) == CGPoint(x: 0.25, y: 0.5))
    #expect(ZoomMap.place(CGPoint(x: -10, y: 70), in: map) == CGPoint(x: 0, y: 1))
  }

  @Test("a push lines the map's edge it goes toward, two for a corner, and none without a push")
  func pushedEdges() {
    let map = CGSize(width: 84, height: 54)
    #expect(ZoomMap.edges(.zero, in: map).isEmpty)
    let right = ZoomMap.edges(CGPoint(x: 1, y: 0), in: map)
    #expect(right.count == 1)
    #expect(right.first.map { $0.from.x == 84 && $0.to.x == 84 && $0.to.y == 54 } == true)
    let up = ZoomMap.edges(CGPoint(x: 0, y: -1), in: map)
    #expect(up.first.map { $0.from.y == 0 && $0.to.y == 0 && $0.to.x == 84 } == true)
    #expect(ZoomMap.edges(CGPoint(x: -1, y: 1), in: map).count == 2)
  }
}
