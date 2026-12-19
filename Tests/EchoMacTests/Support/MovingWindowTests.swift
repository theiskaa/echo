import AppKit
import Testing

@MainActor
struct MovingWindowTests {
  @Test("the test window keeps a frame taller and wider than any screen, where the screen would pull a shown one in")
  func keepsFrame() {
    let window = MovingWindow()
    let huge = CGRect(x: -3000, y: -3000, width: 20_000, height: 20_000)
    window.setFrame(huge, display: false)
    #expect(window.frame == huge)
    window.close()
  }
}
