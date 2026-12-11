import CoreGraphics
import Testing

@testable import EchoMobile

struct StageZoomTests {
  // An upright phone's Fit for a 14-inch MacBook Pro: about a quarter of a screen point for each of its points.
  private let fit: CGFloat = 0.25

  @Test("a zoom at or under Fit is Fit")
  func underFit() {
    #expect(StageZoom(0.2, fit: fit) == .fit)
    #expect(StageZoom(fit, fit: fit) == .fit)
    #expect(StageZoom(0.6, fit: fit) == .zoomed(0.6))
  }

  @Test("a zoom never passes the most")
  func most() {
    let far = StageZoom.zoomed(9)
    #expect(StageZoom(9, fit: fit) == .zoomed(StageZoom.most))
    #expect(far.value(fit: fit) == StageZoom.most)
  }

  @Test("a zoom that ends near Fit lands on it, and one farther stays where it ended")
  func endsNearFit() {
    #expect(StageZoom.settled(0.26, fit: fit) == .fit)
    #expect(StageZoom.settled(1.6, fit: fit) == .zoomed(1.6))
  }

  @Test("Fit follows a turned room, and a zoom under the turned room's Fit shows at it")
  func turnedRoom() {
    let under = StageZoom.zoomed(0.3)
    #expect(StageZoom.fit.value(fit: 0.33) == 0.33)
    #expect(under.value(fit: 0.33) == 0.33)
  }

  @Test("any zoom past Fit has the whole room, as 100% does")
  func scale() {
    #expect(StageZoom.fit.scale == .fit)
    #expect(StageZoom.zoomed(0.6).scale == .actual)
  }
}
