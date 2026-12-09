import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageViewportTests {
  private let landscape = CGSize(width: 2732, height: 2048)
  private let portrait = CGSize(width: 2048, height: 2732)

  @Test("the viewport is the stage's pixels, sent once per size")
  func oncePerSize() {
    var viewport = StageViewport()
    #expect(viewport.resized(landscape) == nil)
    viewport.newSession()
    #expect(viewport.shows(1) == Viewport(display: 1, width: 2732, height: 2048))
    #expect(viewport.resized(landscape) == nil)
    #expect(viewport.shows(1) == nil)
    #expect(viewport.resized(portrait) == Viewport(display: 1, width: 2048, height: 2732))
    viewport.newSession()
    #expect(viewport.shows(1) == Viewport(display: 1, width: 2048, height: 2732))
  }

  @Test("nothing is sent after the scene leaves the foreground")
  func nothingInBackground() {
    var viewport = StageViewport()
    _ = viewport.resized(landscape)
    viewport.newSession()
    _ = viewport.shows(1)
    viewport.hold(.background)
    #expect(viewport.resized(portrait) == nil)
    #expect(viewport.ask() == nil)
    viewport.newSession()
    #expect(viewport.shows(2) == nil)
    #expect(viewport.release(.background) == Viewport(display: 2, width: 2048, height: 2732))
  }

  @Test("a live resize sends the size it ends at, once")
  func liveResize() {
    var viewport = StageViewport()
    _ = viewport.resized(landscape)
    viewport.newSession()
    _ = viewport.shows(1)
    viewport.hold(.resizing)
    #expect(viewport.resized(CGSize(width: 2200, height: 2048)) == nil)
    #expect(viewport.resized(portrait) == nil)
    #expect(viewport.release(.resizing) == Viewport(display: 1, width: 2048, height: 2732))
    #expect(viewport.resized(portrait) == nil)
  }
}
