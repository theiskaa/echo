import CoreGraphics
import Testing

@testable import EchoFront

struct TypingZoomTests {
  private let middle = CGPoint(x: 0.3, y: 0.4)

  @Test("a keyboard over a phone's Fit zooms to 100%")
  func phoneZooms() {
    var zoom = TypingZoom()
    let target = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    #expect(target == .zoomed(1))
  }

  @Test("the keyboard zooms to the zoom to type from any zoom a fifth or more under it, with no step at 60%, never out")
  func noCliff() {
    for fit in [0.25, 0.59, 0.6, 0.61, 0.78, 0.83] as [CGFloat] {
      var zoom = TypingZoom()
      #expect(zoom.keyboardCame(over: .fit, middle: nil, fit: fit, caret: nil) == .zoomed(1))
    }
    for shown in [PictureZoom.fit, .zoomed(0.9), .zoomed(1.2)] {
      var zoom = TypingZoom()
      #expect(zoom.keyboardCame(over: shown, middle: nil, fit: 0.85, caret: nil) == nil)
    }
  }

  @Test("the caret's height sizes the zoom so its text shows as 13-point text does at the zoom to type, within bounds")
  func caretSizes() {
    let sized: [(CGFloat?, PictureZoom)] = [
      (16, .zoomed(1)), (12, .zoomed(16.0 / 12)), (32, .zoomed(0.5)), (8, .zoomed(2)), (7.9, .zoomed(1)),
      (4, .zoomed(1)), (100, .zoomed(1)), (nil, .zoomed(1)),
    ]
    for (caret, wanted) in sized {
      var zoom = TypingZoom()
      #expect(zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: caret) == wanted)
    }
    var large = TypingZoom()
    #expect(large.keyboardCame(over: .fit, middle: nil, fit: 0.5, caret: 32) == nil)
  }

  @Test("the caret's height is its share of the display's height in the Mac's points, and unknown with either unknown")
  func caretHeight() {
    let caret = CGRect(x: 0.5, y: 0.5, width: 0.001, height: 1.0 / 64)
    let points = CGSize(width: 2560, height: 1440)
    #expect(TypingZoom.caretHeight(caret, on: points) == 22.5)
    #expect(TypingZoom.caretHeight(nil, on: points) == nil)
    #expect(TypingZoom.caretHeight(caret, on: nil) == nil)
  }

  @Test("focus leaving the field keeps the zoom, and its keyboard coming back zooms nothing more")
  func focusKeeps() {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    let back = zoom.keyboardWent(byPerson: false)
    #expect(back == nil)
    let again = zoom.keyboardCame(over: .zoomed(1), middle: middle, fit: 0.25, caret: nil)
    #expect(again == nil)
    #expect(zoom.before != nil)
  }

  @Test("hide keyboard goes back to the zoom and middle from before")
  func hideGoesBack() throws {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .zoomed(0.4), middle: middle, fit: 0.25, caret: nil)
    let went = zoom.keyboardWent(byPerson: true)
    let back = try #require(went)
    #expect(back.zoom == .zoomed(0.4))
    #expect(back.middle == middle)
    #expect(zoom.before == nil)
  }

  @Test("a pan or a zoom meanwhile leaves the view as the person left it")
  func movedStays() {
    var panned = TypingZoom()
    _ = panned.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    panned.personMoved()
    let afterPan = panned.keyboardWent(byPerson: true)
    #expect(afterPan == nil)
    var zoomed = TypingZoom()
    _ = zoomed.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    zoomed.personMoved(to: 1.4, fit: 0.25, typing: true)
    let afterZoom = zoomed.keyboardWent(byPerson: true)
    #expect(afterZoom == nil)
  }

  @Test("a zoom chosen while it holds teaches no zoom to type, and Fit chosen ends it")
  func chosenTeachesNothing() {
    var zoom = TypingZoom(zoom: 1.5)
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    zoom.personMoved()
    #expect(zoom.zoom == 1.5)
    #expect(zoom.moved)
    #expect(zoom.before != nil)
    zoom.personMoved(atFit: true)
    #expect(zoom.before == nil)
  }

  @Test("a pinch while typing becomes the next typing zoom, and a pinch back to Fit ends it")
  func pinchKept() {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    zoom.personMoved(to: 1.5, fit: 0.25, typing: true)
    #expect(zoom.zoom == 1.5)
    zoom.personMoved(to: 0.25, fit: 0.25, typing: true)
    #expect(zoom.before == nil)
    let next = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: nil)
    #expect(next == .zoomed(1.5))
  }

  @Test("a pinch while typing large text is kept as the size the text shows at, so smaller text zooms further")
  func pinchKeptForText() {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: 32)
    zoom.personMoved(to: 0.75, fit: 0.25, typing: true, caret: 32)
    #expect(zoom.zoom == 1.5)
    zoom.personMoved(to: 0.25, fit: 0.25, typing: true)
    #expect(zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25, caret: 16) == .zoomed(1.5))
  }

  @Test("it zooms about the caret, else the last click, else the pointer")
  func anchor() {
    let caret = CGRect(x: 0.5, y: 0.5, width: 0.002, height: 0.02)
    let click = CGPoint(x: 0.1, y: 0.2)
    let pointer = CGPoint(x: 0.9, y: 0.9)
    #expect(TypingZoom.anchor(caret: caret, click: click, pointer: pointer) == CGPoint(x: caret.midX, y: caret.midY))
    #expect(TypingZoom.anchor(caret: nil, click: click, pointer: pointer) == click)
    #expect(TypingZoom.anchor(caret: nil, click: nil, pointer: pointer) == pointer)
  }

  @Test("the keyboard's room is still to come as it comes up with none taken, and to go as it goes with room taken")
  func roomComing() {
    #expect(TypingZoom.roomComing(keyboardUp: true, keyboard: 0, floating: false))
    #expect(!TypingZoom.roomComing(keyboardUp: true, keyboard: 300, floating: false))
    #expect(!TypingZoom.roomComing(keyboardUp: true, keyboard: 0, floating: true))
    #expect(TypingZoom.roomComing(keyboardUp: false, keyboard: 300, floating: false))
    #expect(!TypingZoom.roomComing(keyboardUp: false, keyboard: 0, floating: false))
  }
}
