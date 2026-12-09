#if os(iOS)
  import UIKit

  extension StageSystem {
    // What the time taken is for, as the system's logs name it.
    private static let closing = "Close the visit's link"

    /// The app's own: its idle timer, and the time iOS gives an app going to the background.
    static let live = StageSystem(
      keepsScreenLit: { UIApplication.shared.isIdleTimerDisabled = $0 },
      beginTime: { UIApplication.shared.beginBackgroundTask(withName: closing, expirationHandler: $0).rawValue },
      endTime: { UIApplication.shared.endBackgroundTask(UIBackgroundTaskIdentifier(rawValue: $0)) }
    )
  }
#else
  extension StageSystem {
    /// Off iOS, where the stage runs only in tests, there is nothing of the system's to ask.
    static let live = StageSystem.inert
  }
#endif
