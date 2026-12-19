#if os(iOS)
  import EchoFront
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
    /// (``SignalReadings``). The monitor, the observers and the hold on battery monitoring last only while the stream
    /// is read. The battery's level and state are logged as they change, for reading a run afterwards.
    ///
    /// - Parameter battery: The app's battery monitoring, which every window's signals hold.
    /// - Returns: The signals.
    static func live(battery: BatteryWatch) -> DeviceSignals {
      DeviceSignals {
        AsyncStream { readings in
          // Unstructured: follows the device for as long as the stream is read; cancelled as it ends, which stops the
          // path monitor and the observers and lets go of battery monitoring.
          let following = Task { @MainActor in
            await follow(battery: battery) { readings.yield($0) }
          }
          readings.onTermination = { _ in following.cancel() }
        }
      }
    }

    // Tells the reading once the network's first path has come, then each one that differs, until cancelled. The
    // system posts its notifications on a queue of its own; each is taken on the main actor, where the device is read
    // again.
    @MainActor
    private static func follow(battery: BatteryWatch, _ tell: (SavingFacts) -> Void) async {
      let device = UIDevice.current
      battery.hold()
      defer { battery.release() }
      // The thermal state is read before its notification is followed, as Foundation asks.
      var readings = SignalReadings()
      var battery = read(device, into: &readings.facts).line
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
          let now = read(device, into: &readings.facts).line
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

    // The device's heat, Low Power Mode and power as they are now, and the battery its power was read from.
    @MainActor
    private static func read(_ device: UIDevice, into facts: inout SavingFacts) -> Battery {
      let process = ProcessInfo.processInfo
      let battery = Battery(device)
      facts.heat = Heat(process.thermalState)
      facts.lowPowerMode = process.isLowPowerModeEnabled
      facts.onPower = battery.onPower
      return battery
    }
  }
#endif
