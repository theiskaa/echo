#if os(iOS)
  import UIKit
#endif

extension BatteryWatch {
  /// The app's own: the device's battery monitoring. Off iOS, where only tests build this, there is none to turn.
  ///
  /// - Returns: The watch, for the app's life.
  static func live() -> BatteryWatch {
    #if os(iOS)
      BatteryWatch { UIDevice.current.isBatteryMonitoringEnabled = $0 }
    #else
      BatteryWatch { _ in }
    #endif
  }
}
