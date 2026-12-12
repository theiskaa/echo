#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageGesturesTests {
    @Test("control starting or stopping cuts a secondary click under way short, and leaves it on for the next")
    func controlCutsClicks() {
      let gestures = StageGestures()
      let view = UIView()
      let click = CountedTap()
      gestures.click(click, on: view)
      #expect(gestures.apply(.trackpad, controlling: false))
      #expect(click.offs == 0)
      #expect(gestures.apply(.trackpad, controlling: true))
      #expect(click.offs == 1)
      #expect(click.isEnabled)
      #expect(gestures.apply(.touch, controlling: true))
      #expect(click.offs == 1)
      #expect(gestures.apply(.touch, controlling: false))
      #expect(click.offs == 2)
    }
  }
#endif
