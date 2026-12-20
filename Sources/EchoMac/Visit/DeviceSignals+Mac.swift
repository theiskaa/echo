import EchoFront
import Foundation
import Network

extension DeviceSignals {
  // What changed: something of the Mac itself, read again, or its network's path.
  private enum Change {
    case device
    case path(NWPath)
  }

  /// This Mac's own: its thermal state and Low Power Mode as the system posts their changes, and whether its network
  /// is metered, as an iPhone's hotspot, or in Low Data Mode, from a path monitor, whose first path the first reading
  /// waits for (``SignalReadings``). A Mac's battery isn't read: it changes nothing Echo saves, so whether it is on
  /// power is never said. The monitor and the observers last only while the stream is read.
  static let mac = DeviceSignals {
    AsyncStream { readings in
      // Unstructured: follows the Mac for as long as the stream is read; cancelled as it ends, which stops the path
      // monitor and the observers.
      let following = Task { @MainActor in
        await follow { readings.yield($0) }
      }
      readings.onTermination = { _ in following.cancel() }
    }
  }

  // Tells the reading once the network's first path has come, then each one that differs, until cancelled. The system
  // posts its notifications on a queue of its own; each is taken on the main actor, where the Mac is read again.
  @MainActor
  private static func follow(_ tell: (SavingFacts) -> Void) async {
    // The thermal state is read before its notification is followed, as Foundation asks.
    var readings = SignalReadings()
    readings.facts.onPower = nil
    read(into: &readings.facts)
    let (changes, changed) = AsyncStream<Change>.makeStream()
    let center = NotificationCenter.default
    let names = [ProcessInfo.thermalStateDidChangeNotification, .NSProcessInfoPowerStateDidChange]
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
        read(into: &readings.facts)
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

  // The Mac's heat and Low Power Mode as they are now.
  @MainActor
  private static func read(into facts: inout SavingFacts) {
    let process = ProcessInfo.processInfo
    facts.heat = Heat(process.thermalState)
    facts.lowPowerMode = process.isLowPowerModeEnabled
  }
}
