import CoreGraphics
import Testing

@testable import EchoMobile

struct TypingZoomTests {
  private let middle = CGPoint(x: 0.3, y: 0.4)

  @Test("a keyboard over a phone's Fit zooms to 100%")
  func phoneZooms() {
    var zoom = TypingZoom()
    let target = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    #expect(target == .zoomed(1))
  }

  @Test("a keyboard over the Duo open sideways or an iPad sideways zooms nothing, and over an upright iPad zooms")
  func byTheTextsSize() {
    for fit in [0.61, 0.78] as [CGFloat] {
      var zoom = TypingZoom()
      let target = zoom.keyboardCame(over: .fit, middle: nil, fit: fit)
      #expect(target == nil)
    }
    var upright = TypingZoom()
    let target = upright.keyboardCame(over: .fit, middle: nil, fit: 0.54)
    #expect(target == .zoomed(1))
  }

  @Test("focus leaving the field keeps the zoom, and its keyboard coming back zooms nothing more")
  func focusKeeps() {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    let back = zoom.keyboardWent(byPerson: false)
    #expect(back == nil)
    let again = zoom.keyboardCame(over: .zoomed(1), middle: middle, fit: 0.25)
    #expect(again == nil)
    #expect(zoom.before != nil)
  }

  @Test("hide keyboard goes back to the zoom and middle from before")
  func hideGoesBack() throws {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .zoomed(0.4), middle: middle, fit: 0.25)
    let went = zoom.keyboardWent(byPerson: true)
    let back = try #require(went)
    #expect(back.zoom == .zoomed(0.4))
    #expect(back.middle == middle)
    #expect(zoom.before == nil)
  }

  @Test("a pan or a zoom meanwhile leaves the view as the person left it")
  func movedStays() {
    var panned = TypingZoom()
    _ = panned.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    panned.personMoved(to: nil, fit: 0.25, typing: true)
    let afterPan = panned.keyboardWent(byPerson: true)
    #expect(afterPan == nil)
    var zoomed = TypingZoom()
    _ = zoomed.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    zoomed.personMoved(to: 1.4, fit: 0.25, typing: true)
    let afterZoom = zoomed.keyboardWent(byPerson: true)
    #expect(afterZoom == nil)
  }

  @Test("a pinch while typing becomes the next typing zoom, and a pinch back to Fit ends it")
  func pinchKept() {
    var zoom = TypingZoom()
    _ = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    zoom.personMoved(to: 1.5, fit: 0.25, typing: true)
    #expect(zoom.zoom == 1.5)
    zoom.personMoved(to: 0.25, fit: 0.25, typing: true)
    #expect(zoom.before == nil)
    let next = zoom.keyboardCame(over: .fit, middle: nil, fit: 0.25)
    #expect(next == .zoomed(1.5))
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
