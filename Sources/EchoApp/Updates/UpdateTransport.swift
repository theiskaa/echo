import Foundation

/// How the updater reaches its feed and image: over HTTPS, never following a redirect, each kind of request within its
/// own time. The tests hand in their own.
nonisolated struct UpdateTransport: Sendable {
  /// Fetches a small document, stopping one longer than `limit` bytes.
  let fetch: @Sendable (_ url: URL, _ limit: Int64) async throws -> (Data, URLResponse)
  /// Downloads a file to a temporary location, reporting the bytes received so far, and stops once more than `limit`
  /// bytes came. The caller owns the file.
  let download:
    @Sendable (_ url: URL, _ limit: Int64, _ received: @escaping @Sendable (Int64) -> Void) async throws -> (
      URL, URLResponse
    )
}
