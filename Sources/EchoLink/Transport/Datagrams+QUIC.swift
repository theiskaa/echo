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
        guard Self.fits(datagram.count, in: LinkParameters.quic(of: connection)?.usableDatagramFrameSize) else {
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

  /// Whether a datagram may go on a connection that says it carries `usable` bytes in one now: none longer does.
  ///
  /// Network read 0 on loopback, before and after the channel opened, so 0 says nothing, as a connection that is gone
  /// says nothing: its send then fails by itself.
  ///
  /// - Parameters:
  ///   - size: The datagram's bytes.
  ///   - usable: What the connection says it carries, if it says.
  /// - Returns: Whether it may go.
  static func fits(_ size: Int, in usable: Int?) -> Bool {
    guard let usable, usable > 0 else {
      return true
    }
    return size <= usable
  }
}
