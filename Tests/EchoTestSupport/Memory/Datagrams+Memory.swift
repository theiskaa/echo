import EchoLink
import Foundation
import Synchronization

extension Datagrams {
  /// The two ends of a connection's datagrams in memory, each receiving what the other sends, each datagram meeting the
  /// fate its number says, counted from 0 on each side. As on QUIC, what arrives before the receiving end opened its
  /// channel is dropped, and a receive cancelled while it waits ends that end's datagrams.
  ///
  /// - Parameter fate: What becomes of the datagram of each number.
  /// - Returns: The two ends, and a function that ends both.
  public static func memoryPair(
    fate: @escaping @Sendable (Int) -> DatagramFate = { _ in .arrives }
  ) -> (first: Datagrams, second: Datagrams, close: @Sendable () -> Void) {
    let forward = MemoryPipe()
    let backward = MemoryPipe()
    // Each end's channel opens once, for good, as an ending fires once.
    let forwardOpen = Ending()
    let backwardOpen = Ending()
    return (
      end(sending: (forward, forwardOpen), receiving: (backward, backwardOpen), fate: fate),
      end(sending: (backward, backwardOpen), receiving: (forward, forwardOpen), fate: fate),
      {
        forward.close()
        backward.close()
      }
    )
  }

  private static func end(
    sending: (pipe: MemoryPipe, opened: Ending),
    receiving: (pipe: MemoryPipe, opened: Ending),
    fate: @escaping @Sendable (Int) -> DatagramFate
  ) -> Datagrams {
    // How many went, and those held back with how many more must go before each.
    let road = Mutex((sent: 0, held: [(Data, Int)]()))
    return Datagrams(
      open: {
        receiving.opened.finish()
        return true
      },
      send: { (datagram: Data) async throws(LinkError) in
        let due = road.withLock { road -> [Data] in
          let number = road.sent
          road.sent += 1
          var due: [Data] = []
          var waiting: [(Data, Int)] = []
          // Those held before this one count it as one more gone after them.
          for (late, count) in road.held {
            if count <= 1 {
              due.append(late)
            } else {
              waiting.append((late, count - 1))
            }
          }
          switch fate(number) {
          case .arrives: due.insert(datagram, at: 0)
          case .lost: break
          case .twice: due.insert(contentsOf: [datagram, datagram], at: 0)
          case .late(let count): waiting.append((datagram, count))
          }
          road.held = waiting
          return due
        }
        guard sending.opened.hasEnded else {
          return
        }
        for datagram in due {
          try sending.pipe.put(datagram)
        }
      },
      receive: { () async throws(LinkError) -> Data in
        receiving.opened.finish()
        return try await receiving.pipe.take {
          receiving.pipe.close()
        }
      }
    )
  }
}
