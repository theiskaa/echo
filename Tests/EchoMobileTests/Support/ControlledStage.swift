#if os(iOS)
  import EchoTestClock
  import EchoUI
  import UIKit

  @testable import EchoMobile

  /// Studio controlled at Fit on a stage the size of `room`, in a window of the test's own: each run makes its pane,
  /// stage and window afresh, times the pane's waits on `clock`, and its refreshes too, the refreshes' clock reading
  /// the seconds `clock` has moved since the run began, never the device's; and it hides the window and lets all of it
  /// go as the run returns, so nothing one run made is left for another.
  @MainActor
  struct ControlledStage {
    /// The room the picture has, whose whole the stage takes.
    var room: PictureRoom
    /// What the pane's waits and the stage's refreshes are timed on.
    var clock: ManualClock
    /// How fingers point on it.
    var pointing = TouchMode.touch
    /// The kind of device it runs on.
    var device = DeviceKind.iPhone

    /// Runs `body` on a stage made for it, laid out in its room.
    ///
    /// - Parameter body: What the test does with the stage and its pane, without waiting.
    /// - Returns: What `body` returns.
    /// - Throws: What `body` throws, or an issue when there is no window to show the stage in.
    func run<Result>(_ body: (StageView, StagePane) throws -> Result) throws -> Result {
      try UIWindow.test { window in
        let start = clock.now
        let pane = StageSample.pane(
          pointing: pointing,
          shape: nil,
          device: device,
          clock: clock,
          refreshTime: { [clock] in start.duration(to: clock.now) / .seconds(1) }
        )
        pane.room(room)
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room.whole)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        return try body(stage, pane)
      }
    }
  }
#endif
