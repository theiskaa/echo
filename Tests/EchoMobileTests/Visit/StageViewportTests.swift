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
}
