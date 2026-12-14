import Foundation

/// The connection's datagrams: messages that may be lost, come twice or out of order, and are never waited for, as
/// sound goes. A seam: QUIC carries them between Macs, and memory carries them in tests. One reader takes them for the
/// link's life, and a pending receive is never cancelled while the link stays in use: on QUIC that ends the channel,
/// though not the connection.
public struct Datagrams: Sendable {
  /// The longest datagram sent or taken, in bytes: well under what each Mac offers (``LinkParameters``) and any path's
  /// packet.
  public static let longest = 1_000

  private let openChannel: @Sendable () async -> Bool
  private let sendBytes: @Sendable (Data) async throws(LinkError) -> Void
  private let receiveBytes: @Sendable () async throws(LinkError) -> Data

  /// Datagrams from their halves.
  ///
  /// - Parameters:
  ///   - open: Opens the channel, and says whether it is open.
  ///   - send: Sends one datagram.
  ///   - receive: Waits for the next one.
  public init(
    open: @escaping @Sendable () async -> Bool = { true },
    send: @escaping @Sendable (Data) async throws(LinkError) -> Void,
    receive: @escaping @Sendable () async throws(LinkError) -> Data
  ) {
    openChannel = open
    sendBytes = send
    receiveBytes = receive
  }

  /// None: what a link that can't carry datagrams has. It never opens, a send fails as not opened, and a receive as
  /// closed.
  public static let none = Datagrams(
    open: { false },
    send: { (_: Data) async throws(LinkError) in throw .notOpened },
    receive: { () async throws(LinkError) -> Data in throw .closed }
  )

  /// Opens the channel, for a side about to be sent datagrams: Network drops what arrives before this side's channel is
  /// open (macOS 27, loopback), so a viewer opens it before it says it is ready for sound.
  ///
  /// - Returns: Whether it is open: false when the other Mac offered none, or the connection ended.
  public func open() async -> Bool {
    await openChannel()
  }

  /// Sends one datagram, which may never arrive.
  ///
  /// - Parameter datagram: Its bytes, at most ``longest``.
  /// - Throws: ``LinkError/notOpened`` when the other Mac offered no datagrams or one is longer than ``longest``,
  ///   ``LinkError/closed`` when the connection has ended.
  public func send(_ datagram: Data) async throws(LinkError) {
    guard datagram.count <= Self.longest else {
      throw .notOpened
    }
    try await sendBytes(datagram)
  }

  /// The next datagram, as it arrived: one longer than ``longest`` is dropped here.
  ///
  /// - Returns: Its bytes.
  /// - Throws: ``LinkError/closed`` when the connection has ended, or this side offered none.
  public func receive() async throws(LinkError) -> Data {
    while true {
      let datagram = try await receiveBytes()
      if datagram.count <= Self.longest {
        return datagram
      }
    }
  }
}

#if DEBUG
  extension Datagrams {
    /// The same datagrams, carrying nothing either way while `fault` holds their link.
    ///
    /// - Parameters:
    ///   - fault: The fault.
    ///   - number: The link's number under it.
    /// - Returns: The datagrams.
    func held(by fault: LinkFault, as number: Int) -> Datagrams {
      Datagrams(
        open: openChannel,
        send: { [sendBytes] (bytes: Data) async throws(LinkError) in
          try await fault.pass(number)
          try await sendBytes(bytes)
        },
        receive: { [receiveBytes] () async throws(LinkError) -> Data in
          let bytes = try await receiveBytes()
          try await fault.pass(number)
          return bytes
        }
      )
    }
  }
#endif
