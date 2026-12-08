extension LinkDialer {
  // How long an address is tried alone before the next starts, the earlier still running: RFC 8305's own attempt
  // delay. It outlasts a handshake on the shared Mac's own network, so at home no second dial starts (two handshakes
  // to a .local name, over a cable's network link: 57 and 32 ms), and a first address gone stale costs this, once.
  static let headStart = Duration.milliseconds(250)

  /// Dials each address, the first at once and each next ``headStart`` after the one before, the earlier still
  /// running, and takes the first that connects. The others are cancelled, and what one of them made after that is
  /// handed to `lost`. Each is given the time left of `limit`, so the race keeps the dial's limit. An address that
  /// answers with another key is that address failing, so a stranger at a stale address can't end the race.
  ///
  /// - Parameters:
  ///   - addresses: The addresses, in order.
  ///   - limit: How long the whole race tries.
  ///   - pause: Waits out a head start.
  ///   - dial: Dials one address within the time given.
  ///   - lost: Given what a dial made after another won, to close.
  /// - Returns: What the first dial to connect made.
  /// - Throws: ``LinkError/otherKey(_:)`` when none connected and an address answered with another key; else the first
  ///   address's error, ``LinkError/closed`` when the race was cancelled.
  public static func race<Value: Sendable>(
    _ addresses: [String],
    within limit: Duration,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    dial: @escaping @Sendable (String, Duration) async throws(LinkError) -> Value,
    lost: @escaping @Sendable (Value) -> Void
  ) async throws(LinkError) -> Value {
    let outcome = await withTaskGroup(of: (Int, Result<Value, LinkError>)?.self) { group in
      for (index, address) in addresses.enumerated() {
        let wait = headStart * index
        group.addTask {
          if wait > .zero, (try? await pause(wait)) == nil {
            return nil
          }
          let dialled = await Result { () async throws(LinkError) in try await dial(address, limit - wait) }
          return (index, dialled)
        }
      }
      var won: Value?
      var failures: [Int: LinkError] = [:]
      for await case (let index, let dialled)? in group {
        switch dialled {
        case .success(let value) where won == nil:
          won = value
          group.cancelAll()
          Log.link.notice("Address \(index + 1, privacy: .public) of \(addresses.count, privacy: .public) connected")
        case .success(let value):
          lost(value)
        case .failure(let error):
          failures[index] = error
        }
      }
      if let won {
        return Result<Value, LinkError>.success(won)
      }
      let errors = addresses.indices.compactMap { failures[$0] }
      let otherKey = errors.first { if case .otherKey = $0 { true } else { false } }
      return .failure(otherKey ?? errors.first ?? .closed)
    }
    return try outcome.get()
  }
}
