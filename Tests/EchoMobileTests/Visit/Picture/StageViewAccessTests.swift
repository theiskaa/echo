#if os(iOS)
  import CoreGraphics
  import EchoTestClock
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewAccessTests {
    @Test(
      "a VoiceOver finger reaches a Mac being controlled only after a double tap, as the hint says, and pans at once",
      arguments: [TouchMode.touch, .trackpad]
    )
    func touchesWait(pointing: TouchMode) throws {
      let room = PictureRoom(whole: CGSize(width: 402, height: 700))
      let controlled = ControlledStage(room: room, clock: ManualClock(), pointing: pointing)
      try controlled.run { stage, pane in
        #expect(stage.accessibilityDirectTouchOptions == .requiresActivation)
        #expect(stage.accessibilityHint == MobileWords.controlHint(StageSample.mac, pointing: pointing))
        pane.draw(.studio(.watching))
        #expect(stage.accessibilityDirectTouchOptions.isEmpty)
        #expect(stage.accessibilityHint == nil)
      }
    }
  }
#endif
