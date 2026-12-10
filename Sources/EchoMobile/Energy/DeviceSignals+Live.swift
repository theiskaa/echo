#if os(iOS)
  import Foundation
  import Network
  import UIKit

  extension DeviceSignals {
    // What changed: something of the device itself, read again, or its network's path.
    private enum Change {
      case device
      case path(NWPath)
    }

    /// The device's own: its thermal state, Low Power Mode and battery as the system posts their changes, and whether
    /// its network is metered or in Low Data Mode, from a path monitor, whose first path the first reading waits for
    /// (``SignalReadings``). The monitor, the observers and battery monitoring last only while the stream is read. The
    /// battery's level and state are logged as they change, for reading a run afterwards.
    static let live = DeviceSignals {
      AsyncStream { readings in
        // Unstructured: follows the device for as long as the stream is read; cancelled as it ends, which stops the
        // path monitor and the observers and turns battery monitoring off.
        let following = Task { @MainActor in
          await follow { readings.yield($0) }
        }
        readings.onTermination = { _ in following.cancel() }
      }
    }

    // Tells the reading once the network's first path has come, then each one that differs, until cancelled. The
    // system posts its notifications on a queue of its own; each is taken on the main actor, where the device is read
    // again.
    @MainActor
    private static func follow(_ tell: (SavingFacts) -> Void) async {
      let device = UIDevice.current
      device.isBatteryMonitoringEnabled = true
      defer { device.isBatteryMonitoringEnabled = false }
      // The thermal state is read before its notification is followed, as Foundation asks.
      var readings = SignalReadings()
      read(device, into: &readings.facts)
      var battery = Self.battery(device)
      Log.saving.notice("Battery: \(battery, privacy: .public)")
      let (changes, changed) = AsyncStream<Change>.makeStream()
      let center = NotificationCenter.default
      let names = [
        ProcessInfo.thermalStateDidChangeNotification,
        .NSProcessInfoPowerStateDidChange,
        UIDevice.batteryStateDidChangeNotification,
        UIDevice.batteryLevelDidChangeNotification,
      ]
      let observers = names.map { name in
        center.addObserver(forName: name, object: nil, queue: nil) { _ in changed.yield(.device) }
      }
      defer { observers.forEach(center.removeObserver) }
      let monitor = NWPathMonitor()
      monitor.pathUpdateHandler = { changed.yield(.path($0)) }
      monitor.start(queue: .global(qos: .utility))
      defer { monitor.cancel() }
      for await change in changes {
        switch change {
        case .device:
          read(device, into: &readings.facts)
          let now = Self.battery(device)
          if now != battery {
            battery = now
            Log.saving.notice("Battery: \(now, privacy: .public)")
          }
        case .path(let path):
          readings.path(
            satisfied: path.status == .satisfied,
            metered: path.isExpensive,
            lowDataMode: path.isConstrained
          )
        }
        if let reading = readings.next() {
          tell(reading)
        }
      }
    }

    // The device's heat, Low Power Mode and power as they are now. A battery whose state isn't known counts as
    // unplugged.
    @MainActor
    private static func read(_ device: UIDevice, into facts: inout SavingFacts) {
      let process = ProcessInfo.processInfo
      facts.heat = Heat(process.thermalState)
      facts.lowPowerMode = process.isLowPowerModeEnabled
      facts.onPower = device.batteryState == .charging || device.batteryState == .full
    }

    // The battery's level and state, as the log says them.
    @MainActor
    private static func battery(_ device: UIDevice) -> String {
      let state =
        switch device.batteryState {
        case .unplugged: "unplugged"
        case .charging: "charging"
        case .full: "full"
        case .unknown: "state unknown"
        @unknown default: "state unknown"
        }
      // The level is below zero while it isn't known.
      guard device.batteryLevel >= 0 else {
        return state
      }
      return "\(Double(device.batteryLevel).formatted(.percent.precision(.fractionLength(0)))), \(state)"
    }
  }
#endif
