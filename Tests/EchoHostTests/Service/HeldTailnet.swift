import EchoLink
import EchoWire
import Synchronization

@testable import EchoHost

/// A Tailscale whose every ask is counted, and answered at once or, from the ask numbered `heldFrom` on, once a test
/// lets it go, with the answer that ask has in turn: for a shared Mac's tailnet tested through its sessions.
final class HeldTailnet: Sendable {
  private let asks = Mutex(0)
  private let answers: Mutex<[TailnetAnswer?]>
  private let heldFrom: Int
  private let gate: AsyncStream<Void>
  private let open: AsyncStream<Void>.Continuation

  /// A Tailscale that gives `answers` in turn, the last again once they run out.
  ///
  /// - Parameters:
  ///   - answers: What each ask answers in turn; nil for none.
  ///   - heldFrom: The first ask held until ``letGo()``; none when nil.
  init(_ answers: [TailnetAnswer?], heldFrom: Int? = nil) {
    self.answers = Mutex(answers)
    self.heldFrom = heldFrom ?? .max
    (gate, open) = AsyncStream<Void>.makeStream()
  }

  /// How many asks were made.
  var asked: Int {
    asks.withLock { $0 }
  }

  /// The tailnet to give a service.
  var tailnet: Tailnet {
    Tailnet(macs: { [] }, answer: { await self.answer() })
  }

  /// Lets every held ask answer.
  func letGo() {
    open.finish()
  }

  private func answer() async -> TailnetAnswer? {
    let number = asks.withLock { asks in
      asks += 1
      return asks
    }
    if number >= heldFrom {
      for await _ in gate {}
    }
    return answers.withLock { $0.count > 1 ? $0.removeFirst() : $0.first ?? nil }
  }
}
