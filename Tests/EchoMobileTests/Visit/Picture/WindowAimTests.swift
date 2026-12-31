import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct WindowAimTests {
  private let listed = CGRect(x: 0.1, y: 0.1, width: 0.5, height: 0.5)

  // Window 7 of display 1 chosen.
  private func chosen(at place: CGRect? = nil) -> WindowAim {
    var aim = WindowAim()
    aim.choose(7, listed: place ?? listed, on: 1)
    return aim
  }

  private func word(_ window: UInt32 = 7, on display: UInt32 = 1) throws -> WindowPlaced {
    let place = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
    return WindowPlaced(window: window, display: display, place: place)
  }

  @Test("the picture goes where the Mac says the window stands, also once there, but not once the person panned away")
  func goes() throws {
    var aim = chosen()
    let word = try word()
    #expect(aim.placed(word) == .goes)
    #expect(aim.window?.place == word.place.shares && aim.window?.isReached == false)
    aim.reached()
    #expect(aim.placed(word) == .goes && aim.window?.isReached == true)
    aim.panned()
    #expect(aim.placed(word) == .stays)
  }

  @Test("another window's word changes nothing, and a window that moved to another display or didn't open is left")
  func leaves() throws {
    var aim = chosen()
    #expect(aim.placed(try word(9)) == .stays)
    #expect(aim.placed(try word(on: 2)) == .leaves)
    #expect(aim.placed(nil) == .leaves)
    aim.reached()
    #expect(aim.placed(nil) == .stays)
    var none = WindowAim()
    #expect(none.placed(nil) == .stays)
  }

  @Test("a display opens at the window it was switched to for, at Fit until that is back, else at its own zoom")
  func opens() throws {
    var aim = chosen(at: CGRect(x: 0.999, y: 0.999, width: 0.001, height: 0.001))
    #expect(aim.opens(1) == .fit && aim.holdsZoom)
    #expect(aim.placed(try word()) == .goes)
    let window = aim.window
    #expect(aim.opens(1) == window.map(WindowAim.Opening.window))
    #expect(aim.window?.isReached == true && aim.holdsZoom)
    #expect(aim.opens(1) == .kept)
    #expect(aim.window == nil && !aim.holdsZoom)
    var other = chosen()
    #expect(other.opens(2) == .kept && other.window == nil)
  }

  @Test("a pan of the display before keeps the picture from no window on the one that comes on")
  func pannedBefore() {
    var aim = chosen()
    aim.panned()
    _ = aim.opens(1)
    #expect(aim.window?.isPanned == false)
  }

  @Test("the zoom taken for a window stays the window's as the picture leaves it, until the person zooms by hand")
  func whoseZoom() {
    var aim = chosen()
    #expect(!aim.holdsZoom)
    aim.reached()
    aim.leave()
    #expect(aim.holdsZoom)
    aim.zoomedByHand()
    #expect(!aim.holdsZoom)
  }

  @Test("the pointer moving the view takes it from a window it went to, not from one it is still to go to")
  func pushed() {
    var aim = chosen()
    aim.pushed()
    #expect(aim.window?.isPanned == false)
    aim.reached()
    aim.pushed()
    #expect(aim.window?.isPanned == true)
  }
}
