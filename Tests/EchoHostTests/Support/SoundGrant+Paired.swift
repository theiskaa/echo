@testable import EchoHost

extension SoundGrant {
  /// A grant for a viewer that came in as a paired Mac, as a test that isn't about one let in once seats.
  ///
  /// - Parameters:
  ///   - leave: Whether the viewer may hear this Mac; nil until the person here answered.
  ///   - ask: Asks the person here to answer.
  ///   - hearing: Told when the viewer starts or stops hearing this Mac.
  convenience init(
    leave: Bool?,
    ask: @escaping @Sendable (Bool) async -> Void = { _ in },
    hearing: @escaping @Sendable (Bool) async -> Void = { _ in }
  ) {
    self.init(leave: leave, paired: true, ask: ask, hearing: hearing)
  }
}
