import Network

/// The kind of interface a link's path went over as it connected, which tells a dial over Wi-Fi from one over a cable
/// or a tunnel. A kind alone: never an interface's name or an address.
public enum LinkInterface: Equatable, Sendable {
  /// Wi-Fi.
  case wifi
  /// A cellular network.
  case cellular
  /// Wired Ethernet.
  case wired
  /// Anything else, as a tunnel reads.
  case other

  /// The kind of an interface as Network types it.
  init(_ type: NWInterface.InterfaceType) {
    self =
      switch type {
      case .wifi: .wifi
      case .cellular: .cellular
      case .wiredEthernet: .wired
      default: .other
      }
  }
}
