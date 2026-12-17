#if os(iOS)
  import UIKit

  /// The time iOS gives Echo in the background, as a paused visit lets go of its Mac (``StageSystem/live``): only
  /// while some is held may a copy still coming from that Mac be written to the clipboard off screen
  /// (``Pasteboard/live``), so nothing is written once it ran out or the visit let go.
  @MainActor enum BackgroundTime {
    // The time held, by the system's numbers for it.
    private static var held: Set<Int> = []

    /// Whether any is held now.
    static var isHeld: Bool {
      !held.isEmpty
    }

    /// Asks for time to finish in the background.
    ///
    /// - Parameters:
    ///   - name: What it is for, as the system's logs name it.
    ///   - ranOut: Called if it runs out first, which must let it go at once (``end(_:)``).
    /// - Returns: The time taken, to let go of.
    static func begin(named name: String, ranOut: @escaping @MainActor @Sendable () -> Void) -> Int {
      let time = UIApplication.shared.beginBackgroundTask(withName: name, expirationHandler: ranOut).rawValue
      if time != UIBackgroundTaskIdentifier.invalid.rawValue {
        held.insert(time)
      }
      return time
    }

    /// Lets go of the time taken.
    ///
    /// - Parameter time: What ``begin(named:ranOut:)`` returned.
    static func end(_ time: Int) {
      held.remove(time)
      UIApplication.shared.endBackgroundTask(UIBackgroundTaskIdentifier(rawValue: time))
    }
  }
#endif
