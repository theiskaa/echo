import CoreGraphics
import Testing

@testable import EchoMobile

struct StageRulesTests {
  @Test("the picture is zoomed past Fit only once the display's shape is known")
  func zoomed() {
    #expect(StageRules.zoomed(.zoomed(1), shape: CGSize(width: 1920, height: 1080)))
    #expect(!StageRules.zoomed(.zoomed(1), shape: nil))
    #expect(!StageRules.zoomed(.fit, shape: CGSize(width: 1920, height: 1080)))
  }

  @Test(
    "zoomed, the scroll view scrolls itself while watching, and to two fingers in Touch mode while the pointer glides it"
  )
  func scrollOrGlide() {
    #expect(StageRules.scrollsItself(zoomed: true, controlling: false, mode: .trackpad))
    #expect(StageRules.scrollsItself(zoomed: true, controlling: true, mode: .touch))
    #expect(!StageRules.scrollsItself(zoomed: true, controlling: true, mode: .trackpad))
    #expect(!StageRules.scrollsItself(zoomed: false, controlling: false))
    #expect(StageRules.glides(zoomed: true, controlling: true))
    #expect(!StageRules.glides(zoomed: true, controlling: false))
    #expect(!StageRules.glides(zoomed: false, controlling: true))
  }

  @Test("while the Pencil is down a palm doesn't scroll the picture under it, but while watching the Pencil does")
  func palmScrollsNothing() {
    #expect(!StageRules.scrollsItself(zoomed: true, controlling: true, pencilDown: true))
    #expect(StageRules.scrollsItself(zoomed: true, controlling: false, pencilDown: true))
  }

  @Test("any fingers pan the picture while watching, and two alone while controlling, as one is the Mac's")
  func panFingers() {
    #expect(StageRules.panFingers(controlling: false) == 1...Int.max)
    #expect(StageRules.panFingers(controlling: true) == 2...2)
  }

  @Test(
    "only a finger at the window's edge swipes back while controlling, or past Fit with nothing over the picture, and none while a drag holds the button"
  )
  func holdsSwipeBack() {
    let edge = StageRules.backEdge
    let farther = edge + 1
    #expect(holds(from: farther, controlling: true))
    #expect(!holds(from: edge, controlling: true))
    #expect(holds(from: edge, controlling: true, dragging: true))
    #expect(holds(from: farther, zoomed: true))
    #expect(!holds(from: edge, zoomed: true))
    #expect(!holds(from: farther, zoomed: true, covered: true))
    #expect(!holds(from: farther))
  }

  private func holds(
    from landing: CGFloat,
    zoomed: Bool = false,
    controlling: Bool = false,
    covered: Bool = false,
    dragging: Bool = false
  ) -> Bool {
    StageRules.holdsSwipeBack(
      from: landing,
      zoomed: zoomed,
      controlling: controlling,
      covered: covered,
      dragging: dragging
    )
  }

  @Test("a finger from the window's edge that moves in more than up or down swipes back rather than pans the picture")
  func swipesBack() {
    let edge = StageRules.backEdge
    let across = CGPoint(x: 12, y: 4)
    #expect(StageRules.swipesBack(from: edge, moved: across))
    #expect(!StageRules.swipesBack(from: edge + 1, moved: across))
    #expect(!StageRules.swipesBack(from: edge, moved: CGPoint(x: 4, y: -12)))
    #expect(!StageRules.swipesBack(from: edge, moved: CGPoint(x: -12, y: 4)))
  }
}
