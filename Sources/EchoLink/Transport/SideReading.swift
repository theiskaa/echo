/// How the shared Mac reads what a side stream carried that no session will: one no session took, from when it
/// arrived, and one the session ended, from then, each read and dropped before it is only kept (`EndedConnections`).
struct SideReading<Stream: Sendable>: Sendable {
  /// Reads a stream no session took.
  let unread: @Sendable (Stream) async -> Void
  /// Reads what a stream the session ended left unread.
  let leftover: @Sendable (Stream) async -> Void
}
