import EchoLink
import EchoWire

extension Link {
  /// Reads input up to the release that follows a hold.
  package func awaitRelease() async throws(LinkError) {
    while true {
      if case .letGo = try await input.receive() {
        return
      }
    }
  }

  /// What the viewer said on the control lane until it answered a clock probe sent now. Its reader takes what comes in
  /// order and answers the probe once it has read all said before it, so whatever it sends as it reads those, as the
  /// ask for the tailnet's Macs it sends as it reads a welcome, comes before the answer. Only for a Mac nothing else
  /// reads the control lane of.
  ///
  /// - Returns: The messages before the answer, in order.
  /// - Throws: When the link fails.
  public func saidUntilAnswered() async throws -> [ControlMessage] {
    let id: UInt32 = 9_090
    try await control.send(.clockProbe(ClockProbe(id: id, sent: 1)))
    var said: [ControlMessage] = []
    while true {
      let message = try await control.receive()
      if case .clockReply(let reply) = message, reply.id == id {
        return said
      }
      said.append(message)
    }
  }

  /// What the shared Mac still says on the control lane, read until the link ends, so nothing sent is missed.
  ///
  /// - Returns: The messages, in order.
  package func saidUntilEnded() async -> [ControlMessage] {
    var said: [ControlMessage] = []
    while let message = try? await control.receive() {
      said.append(message)
    }
    return said
  }
}
