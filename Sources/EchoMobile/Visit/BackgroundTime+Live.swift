#if os(iOS)
  import UIKit
#endif

extension BackgroundTime {
  /// The app's own: the time iOS gives an app going to the background. Off iOS, where only tests build this, none is
  /// ever given.
  ///
  /// - Returns: The owner, for the app's life.
  static func live() -> BackgroundTime {
    #if os(iOS)
      BackgroundTime(
        grant: Grant(
          begin: { name, ranOut in
            let time = UIApplication.shared.beginBackgroundTask(withName: name, expirationHandler: ranOut)
            return time == .invalid ? nil : time.rawValue
          },
          end: { UIApplication.shared.endBackgroundTask(UIBackgroundTaskIdentifier(rawValue: $0)) }
        )
      )
    #else
      BackgroundTime(grant: Grant(begin: { _, _ in nil }, end: { _ in }))
    #endif
  }
}
