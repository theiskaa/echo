#if os(iOS)
  import UIKit

  extension StageSystem {
    /// The app's own: its idle timer, and the time iOS gives an app going to the background, held by `time`.
    ///
    /// - Parameter time: The app's background time, which the clipboard reads too.
    /// - Returns: The system.
    static func live(time: BackgroundTime) -> StageSystem {
      StageSystem(keepsScreenLit: { UIApplication.shared.isIdleTimerDisabled = $0 }, time: time)
    }
  }
#endif
