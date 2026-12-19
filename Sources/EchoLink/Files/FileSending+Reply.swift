import EchoWire

extension FileSending {
  /// One read of the receiver's direction, as the sender hears it: a message, the direction's clean end, or a read
  /// that failed, which a reply that isn't a message of the lane is too.
  enum Reply: Sendable, Equatable {
    /// A message.
    case message(FileMessage)
    /// The receiver ended its direction.
    case ended
    /// The read failed, as the stream ended under it, or what came wasn't a message.
    case unreadable(LinkError)

    /// Reads the receiver's next reply.
    ///
    /// - Parameter stream: The transfer's stream.
    /// - Returns: The reply.
    static func next(on stream: SideStream<FileMessage>) async -> Reply {
      do throws(LinkError) {
        guard let message = try await stream.next() else {
          return .ended
        }
        return .message(message)
      } catch {
        return .unreadable(error)
      }
    }

    /// How a transfer ends once the receiver's direction is gone, ended or unreadable: dropped while the receiver
    /// hadn't taken it, and cut once it had, to be taken up again where it stopped.
    ///
    /// - Parameter taken: Whether the receiver took the transfer.
    /// - Returns: The end.
    static func gone(taken: Bool) -> FileEnd {
      taken ? .cut : .dropped
    }
  }
}
