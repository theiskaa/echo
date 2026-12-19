import EchoLink
import Foundation
import Synchronization

extension Datagrams {
  /// The two ends of a connection's datagrams in memory, each receiving what the other sends, each datagram meeting the
  /// fate its number says, counted from 0 on each side. As on QUIC, what arrives before the receiving end opened its
  /// channel is dropped, and a receive cancelled while it waits ends that end's datagrams. Stricter than QUIC, a
  /// receive doesn't open the channel, so a test catches a side that forgets to open it before it asks.
  ///
  /// - Parameters:
  ///   - fate: What becomes of the datagram of each number.
  ///   - submitting: Waited for by each send just before its permission is read and the bytes go, so a test can hold a
  ///     send there.
  /// - Returns: The two ends, and a function that ends both.
  public static func memoryPair(
    fate: @escaping @Sendable (Int) -> DatagramFate = { _ in .arrives },
    submitting: @escaping @Sendable () async -> Void = {}
  ) -> (first: Datagrams, second: Datagrams, close: @Sendable () -> Void) {
    let forward = MemoryPipe()
    let backward = MemoryPipe()
    // Each end's channel opens once, for good, as an ending fires once.
    let forwardOpen = Ending()
    let backwardOpen = Ending()
    return (
      end(sending: (forward, forwardOpen), receiving: (backward, backwardOpen), fate: fate, submitting: submitting),
      end(sending: (backward, backwardOpen), receiving: (forward, forwardOpen), fate: fate, submitting: submitting),
      {
        forward.close()
        backward.close()
      }
    )
  }

  private static func end(
    sending: (pipe: MemoryPipe, opened: Ending),
    receiving: (pipe: MemoryPipe, opened: Ending),
    fate: @escaping @Sendable (Int) -> DatagramFate,
    submitting: @escaping @Sendable () async -> Void
  ) -> Datagrams {
    // How many went, and those held back with how many more must go before each.
    let road = Mutex((sent: 0, held: [(Data, Int)]()))
    return Datagrams(
      open: {
        receiving.opened.finish()
        return true
      },
      send: { (datagram: Data, permitted: @escaping @Sendable () -> Bool) async throws(LinkError) -> Bool in
        await submitting()
        guard permitted() else {
          return false
        }
        let due = try road.withLock { (road) throws(LinkError) -> [Data] in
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
          case .refused: throw .closed
          }
          road.held = waiting
          return due
        }
        guard sending.opened.hasEnded else {
          return true
        }
        for datagram in due {
          try sending.pipe.put(datagram)
        }
        return true
      },
      receive: { () async throws(LinkError) -> Data in
        try await receiving.pipe.take {
          receiving.pipe.close()
        }
      }
    )
  }
}
