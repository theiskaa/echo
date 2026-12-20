import Network

@testable import EchoLink

extension DoorAddress: ExpressibleByStringLiteral {
  /// The address of a host written out, as `NWEndpoint.Host` reads it.
  ///
  /// - Parameter value: The host.
  public init(stringLiteral value: String) {
    self.init(NWEndpoint.Host(value))
  }
}
