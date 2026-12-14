import Foundation
import Network

extension Datagrams {
  /// A QUIC connection's datagrams, its channel opened the first time it is used, each counted by `tally`; one longer
  /// than the connection can carry now isn't sent.
  ///
  /// - Parameters:
  ///   - connection: The connection.
  ///   - tally: Counts what goes and comes.
  ///   - pause: The clock's sleep, which bounds the channel's opening.
  init(
    connection: NetworkConnection<QUIC>,
    counting tally: LinkTally,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) {
    let door = DatagramDoor(connection)
    self.init(
      open: { await door.channel(pause: pause) != nil },
      send: { (datagram: Data) async throws(LinkError) in
        guard let channel = await door.channel(pause: pause) else {
          throw .notOpened
        }
        // What this connection carries in one datagram now, when it says: none longer goes.
        let usable = connection.usableDatagramFrameSize
        guard usable <= 0 || datagram.count <= usable else {
          throw .notOpened
        }
        try await ShieldedSend.send {
          guard (try? await channel.send(datagram)) != nil else {
            return false
          }
          tally.sent(datagram.count)
          return true
        }
      },
      receive: { () async throws(LinkError) -> Data in
        guard let channel = await door.channel(pause: pause) else {
          throw .closed
        }
        do {
          let datagram = try await channel.receive().content
          tally.received(datagram.count)
          return datagram
        } catch {
          throw .closed
        }
      }
    )
  }
}
