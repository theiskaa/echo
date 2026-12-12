#if os(iOS)
  import UIKit

  extension Battery {
    /// The device's battery as it is now; a state the system adds later counts as not known.
    ///
    /// - Parameter device: The device, with its battery monitored.
    init(_ device: UIDevice) {
      let state: State =
        switch device.batteryState {
        case .unplugged: .unplugged
        case .charging: .charging
        case .full: .full
        case .unknown: .unknown
        @unknown default: .unknown
        }
      self.init(state: state, level: device.batteryLevel)
    }
  }
#endif
