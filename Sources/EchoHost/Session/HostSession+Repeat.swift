import EchoLink
import EchoWire

extension HostSession {
  /// How a held key repeats here goes to the viewer once it asked, as the viewer makes the repeats and a viewer from
  /// before would end the session on it; then it is read again at each first key down after every key was up, and
  /// sent only when it changed. No timer reads it. Like a key, it goes only once the session replaced let go and until
  /// this one is handed over or ends: nothing is read, nor told, outside that.
  ///
  /// - Parameters:
  ///   - read: Reads how a held key repeats here.
  ///   - wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func keyRepeat(_ read: @Sendable () async -> KeyRepeatPace, _ wires: Wires) async throws(LinkError) {
    let gate = wires.gate
    var asks = wires.repeatWanted.makeAsyncIterator()
    guard await asks.next() != nil else {
      return
    }
    await gate.released()
    guard gate.permits(.keys) else {
      return
    }
    var said = await read()
    guard gate.permits(.keys) else {
      return
    }
    try await link.control.send(.keyRepeatPace(said))
    for await _ in wires.repeatChecks where gate.permits(.keys) {
      let pace = await read()
      if pace != said, gate.permits(.keys) {
        said = pace
        try await link.control.send(.keyRepeatPace(pace))
      }
    }
  }
}
