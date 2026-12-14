import Foundation
import Network

extension Datagrams {
  /// A QUIC connection's datagrams, its channel opened the first time it is used, each counted by `tally` once handed
  /// over; one longer than the connection says it carries now isn't sent.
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
    let door = DatagramDoor(connection, pause: pause)
    self.init(
      open: { await door.channel() != nil },
      send: { (datagram: Data, permitted: @escaping @Sendable () -> Bool) async throws(LinkError) -> Bool in
        guard let channel = await door.channel() else {
          throw .notOpened
        }
        // What this connection carries in one datagram now, when it says: none longer goes. Network read 0 on
        // loopback, before and after the channel opened, so 0 says nothing.
        let usable = connection.usableDatagramFrameSize
        guard usable <= 0 || datagram.count <= usable else {
          throw .notOpened
        }
        guard permitted() else {
          return false
        }
        do throws(LinkError) {
          try await ShieldedSend.send {
            // The last word, after every wait: nothing withdrawn meanwhile goes.
            guard permitted() else {
              return false
            }
            guard (try? await channel.send(datagram)) != nil else {
              return false
            }
            tally.sentDatagram(datagram.count)
            return true
          }
          return true
        } catch {
          // Withdrawn on the way rather than lost.
          guard permitted() else {
            return false
          }
          throw error
        }
      },
      receive: { () async throws(LinkError) -> Data in
        guard let channel = await door.channel() else {
          throw .closed
        }
        do {
          let datagram = try await channel.receive().content
          tally.receivedDatagram(datagram.count)
          return datagram
        } catch {
          throw .closed
        }
      }
    )
  }
}
