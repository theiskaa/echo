#if os(iOS)
  import UIKit

  extension StageSystem {
    // What the time taken is for, as the system's logs name it.
    private static let closing = "Close the visit's link"

    /// The app's own: its idle timer, and the time iOS gives an app going to the background.
    static let live = StageSystem(
      keepsScreenLit: { UIApplication.shared.isIdleTimerDisabled = $0 },
      beginTime: { BackgroundTime.begin(named: closing, ranOut: $0) },
      endTime: { BackgroundTime.end($0) }
    )
  }
#endif
