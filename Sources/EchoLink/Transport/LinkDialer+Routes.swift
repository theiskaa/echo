extension LinkDialer {
  // How long an address is tried alone before the next starts, the earlier still running: RFC 8305's own attempt
  // delay. It outlasts a handshake on the shared Mac's own network, so at home no second dial starts (two handshakes
  // to a .local name, over a cable's network link: 57 and 32 ms), and a first address gone stale costs this, once.
  static let headStart = Duration.milliseconds(250)
  // How much longer the other addresses are given once one answered with another key, rather than the rest of the
  // limit, so "Not the device you paired" isn't held back by a route this device can't reach. Long enough for a
  // handshake over the tailnet. Not measured: a guess.
  static let afterOtherKey = Duration.seconds(1)

  /// Dials each address, the first at once and each next ``headStart`` after the one before, the earlier still
  /// running, and takes the first that connects. The others are cancelled, and what one of them made after that is
  /// handed to `lost`. Each is given the time left of `limit`, so the race keeps the dial's limit. An address that
  /// answers with another key is that address failing, so a stranger at a stale address can't end the race; the
  /// others are then given ``afterOtherKey`` more. Tailscale found off is its address failing too.
  ///
  /// - Parameters:
  ///   - addresses: The addresses, in order.
  ///   - limit: How long the whole race tries.
  ///   - pause: Waits out a head start, or the time given after another key.
  ///   - dial: Dials one address within the time given.
  ///   - lost: Given what a dial made after another won, to close.
  /// - Returns: What the first dial to connect made.
  /// - Throws: ``LinkError/otherKey(_:)`` when none connected and an address answered with another key; else
  ///   ``LinkError/tailscaleOff(_:)`` when an address found Tailscale off; else the first address's error;
  ///   ``LinkError/closed`` whenever the race was cancelled, what a dial made then handed to `lost`.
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
      for await outcome in group {
        // A pause cut short, or the time given after another key ran out: whatever still dials stops.
        guard let (index, dialled) = outcome else {
          group.cancelAll()
          continue
        }
        switch dialled {
        case .success(let value) where won == nil:
          won = value
          group.cancelAll()
          Log.link.notice("Address \(index + 1, privacy: .public) of \(addresses.count, privacy: .public) connected")
        case .success(let value):
          lost(value)
        case .failure(let error):
          failures[index] = error
          if failures.count == addresses.count {
            group.cancelAll()
          } else if case .otherKey = error {
            group.addTask {
              try? await pause(afterOtherKey)
              return nil
            }
          }
        }
      }
      // Cancelled, the caller gave up: what won is closed, whatever else failed first.
      guard !Task.isCancelled else {
        if let won {
          lost(won)
        }
        return Result<Value, LinkError>.failure(.closed)
      }
      if let won {
        return .success(won)
      }
      let errors = addresses.indices.compactMap { failures[$0] }
      let otherKey = errors.first { if case .otherKey = $0 { true } else { false } }
      let tailscaleOff = errors.first { if case .tailscaleOff = $0 { true } else { false } }
      return .failure(otherKey ?? tailscaleOff ?? errors.first ?? .closed)
    }
    return try outcome.get()
  }
}
