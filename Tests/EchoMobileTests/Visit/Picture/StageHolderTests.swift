#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageHolderTests {
    // iOS brings the keyboard back only for a text input that has stayed in place since its page was left, and no
    // keyboard comes in a test, so its being put back is seen by where it stands.
    @Test("out of its window the stage's text input is put back anew, so no keyboard of before comes with the page")
    func textInputAnew() throws {
      try UIWindow.test { window in
        let holder = StageHolder(pane: nil)
        window.addSubview(holder)
        holder.sendSubviewToBack(holder.stage.typer)
        holder.removeFromSuperview()
        #expect(holder.subviews == [holder.stage, holder.stage.typer])
      }
    }
  }
#endif
