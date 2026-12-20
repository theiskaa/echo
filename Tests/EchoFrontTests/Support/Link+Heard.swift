import EchoLink
import EchoTestSupport
import EchoWire

extension Link {
  /// Returns once the viewer's session has read everything this Mac said so far: it answers this probe after them.
  /// Only for a Mac nothing else reads from.
  func untilHeard() async throws {
    let id: UInt32 = 4_242
    try await control.send(.clockProbe(ClockProbe(id: id, sent: 1)))
    while true {
      if case .clockReply(let reply) = try await control.receive(), reply.id == id {
        return
      }
    }
  }
}
