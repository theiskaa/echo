import EchoWire
import Foundation

/// The connection's datagrams: messages that may be lost, come twice or out of order, and are never waited for, as
/// sound goes. A seam: QUIC carries them between Macs, and memory carries them in tests. One reader takes them for the
/// link's life, and a pending receive is never cancelled while the link stays in use: on QUIC that ends the channel,
/// though not the connection.
public struct Datagrams: Sendable {
  /// Sends one datagram if `permitted` still says yes at the moment it is handed over: whether it went.
  public typealias Send =
    @Sendable (_ datagram: Data, _ permitted: @escaping @Sendable () -> Bool) async throws(LinkError) -> Bool

  /// The longest datagram sent or taken, in bytes: Wire's sound packet at its longest.
  public static let longest = SoundPacket.longest

  private let openChannel: @Sendable () async -> Bool
  private let sendBytes: Send
  private let receiveBytes: @Sendable () async throws(LinkError) -> Data

  /// Datagrams from their halves.
  ///
  /// - Parameters:
  ///   - open: Opens the channel, and says whether it is open.
  ///   - send: Sends one datagram, if its permission still holds as it is handed over.
  ///   - receive: Waits for the next one.
  public init(
    open: @escaping @Sendable () async -> Bool = { true },
    send: @escaping Send,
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
    send: { (_: Data, _: @Sendable () -> Bool) async throws(LinkError) -> Bool in throw .notOpened },
    receive: { () async throws(LinkError) -> Data in throw .closed }
  )

  /// Opens the channel, for a side about to be sent datagrams: Network drops what arrives before this side's channel is
  /// open (macOS 27, loopback), so a viewer opens it before it asks for sound. A cancelled caller stops waiting at
  /// once.
  ///
  /// - Returns: Whether it is open: false when the other Mac offered none, the connection ended, or the caller was
  ///   cancelled.
  public func open() async -> Bool {
    await openChannel()
  }

  /// Sends one datagram, which may never arrive, if `permitted` still says yes once every wait before it is over, the
  /// moment the bytes are handed to the connection: what was withdrawn meanwhile never goes.
  ///
  /// - Parameters:
  ///   - datagram: Its bytes, at most ``longest``.
  ///   - permitted: Read as the bytes are handed over.
  /// - Returns: Whether it was handed over; false when `permitted` said no.
  /// - Throws: ``LinkError/notOpened`` when the other Mac offered no datagrams or one is longer than this connection
  ///   carries, ``LinkError/closed`` when the connection has ended.
  @discardableResult
  public func send(
    _ datagram: Data,
    if permitted: @escaping @Sendable () -> Bool = { true }
  ) async throws(LinkError) -> Bool {
    guard datagram.count <= Self.longest else {
      throw .notOpened
    }
    return try await sendBytes(datagram, permitted)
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
        send: { [sendBytes] (bytes: Data, permitted: @escaping @Sendable () -> Bool) async throws(LinkError) -> Bool in
          try await fault.pass(number)
          return try await sendBytes(bytes, permitted)
        },
        receive: { [receiveBytes] () async throws(LinkError) -> Data in
          let bytes = try await receiveBytes()
          try await fault.pass(number)
          return bytes
        }
      )
    }

    /// The same datagrams, each open of their channel going on only once `wait` returns: a slow open made on purpose.
    ///
    /// - Parameter wait: Waited for before each open.
    /// - Returns: The datagrams.
    func opening(after wait: @escaping @Sendable () async -> Void) -> Datagrams {
      Datagrams(
        open: { [openChannel] in
          await wait()
          return await openChannel()
        },
        send: sendBytes,
        receive: receiveBytes
      )
    }
  }
#endif
