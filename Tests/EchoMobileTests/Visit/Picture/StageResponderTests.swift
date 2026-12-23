#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageResponderTests {
    // What is behind the stage, which closes the window as its scene does.
    private final class Closing: UIView {
      override func performClose(_ sender: Any?) {}
    }

    @Test("over a paused picture ⌘W closes no window and ⌘+ zooms nothing while Control is chosen, not while watching")
    func paused() throws {
      try UIWindow.test { window in
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        let stage = StageView(pane: pane)
        let behind = Closing()
        behind.addSubview(stage)
        window.addSubview(behind)
        let close = #selector(Closing.performClose(_:))
        pane.draw(.studio(.controlling) { .reconnecting($0) })
        #expect(stage.target(forAction: close, withSender: nil) == nil)
        #expect(stage.keyCommands == nil)
        pane.draw(.studio(.watching) { .reconnecting($0) })
        #expect(stage.target(forAction: close, withSender: nil) as? Closing === behind)
        #expect(stage.keyCommands?.count == 1)
      }
    }
  }
#endif
