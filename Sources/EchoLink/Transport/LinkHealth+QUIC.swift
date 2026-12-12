import Foundation
import Network

extension LinkHealth {
  // Network keeps the report itself, so it should come at once; this only bounds one that never comes, so a session
  // ending never waits on it. Such a read keeps the connection until Network answers, so none is started once the
  // connection has ended (`Link.health()`).
  private static let reportLimit = Duration.milliseconds(500)

  /// Reads a connection's health from Network's data transfer report, across all its paths.
  ///
  /// - Parameters:
  ///   - connection: The connection.
  ///   - pause: The clock's sleep, which bounds the wait for the report.
  /// - Returns: The reading, or nil when Network gives none in time or the caller is cancelled.
  static func read(
    _ connection: NetworkConnection<QUIC>,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> LinkHealth? {
    try? await withDeadline(reportLimit, failure: .closed, pause: pause) { () async throws(LinkError) in
      guard let path = try? await connection.dataTransferReport().aggregatePathReport else {
        throw .closed
      }
      return LinkHealth(
        smoothed: .seconds(path.transportSmoothedRTT),
        least: .seconds(path.transportMinimumRTT),
        variance: .seconds(path.transportRTTVariance)
      )
    }
  }
}
