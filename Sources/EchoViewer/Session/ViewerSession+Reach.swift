import EchoLink
import EchoWire

// Reaching the Mac and getting in.
extension ViewerSession {
  // Gets in on the link, pairing the first time, and shows the Mac until the link ends; returns the standby it handed
  // over to, if it did.
  func visit(
    _ link: Link,
    at address: String,
    called macName: String,
    invite: Invite?,
    afterHandover: Bool,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async throws(LinkError) -> Link? {
    // A key paired either way was checked by the person with a code, so a Mac that says it is paired with this one is
    // taken at its word only for a key this one knows, whichever Mac opened which.
    let stored = await store.mac(with: link.peer)
    let known = stored != nil
    let report = calls.report
    let clock = clock
    let hostName = try await Admission.enter(
      link,
      calling: macName,
      as: name,
      knowsMac: known,
      invite: invite,
      asking: { report(.asking) },
      pause: { try await clock.sleep(for: $0) },
      confirm: { code in
        report(.comparing(code))
        return await confirm(code)
      }
    )
    // A Mac opened at one of its routes, as away from its network, is still remembered where it was, so its own
    // network's name isn't lost.
    let kept = stored.flatMap { mac in mac.routes.contains { $0.matches(address) } ? mac.address : nil } ?? address
    try await store.remember(PairedMac(name: hostName, address: kept, key: link.peer, mayConnectHere: false))
    routes = stored?.routes ?? invite?.route.map { [$0] } ?? []
    Log.viewing.notice("Connected")
    if afterHandover {
      // Anything queued before was meant for the silent link or typed over the paused picture, and goes nowhere.
      outbox.replaceWaiting(with: .letGo(LetGo()))
    }
    return try await run(link, name: hostName) { limit async throws(LinkError) in
      // A standby is dialled where this link was reached, then where the Mac is kept, then at its route.
      let reached = try await self.reach(
        address,
        called: macName,
        expecting: link.peer,
        kept: kept,
        routes: self.routes,
        within: limit
      )
      return reached.link
    }
  }

  // Dials the Mac at `address`, then where it is kept and at its route, each a head start after the one before, so one
  // listed at an address gone stale, or that left this network, is still reached; returns the link with the address
  // that reached it. A dial with no key is given no other address and never raced, as the first to answer would be the
  // one paired; a scanned Mac's dial has the code's key, so it is raced before it is paired.
  func reach(
    _ address: String,
    called macName: String,
    expecting key: KeyHash?,
    kept: String? = nil,
    routes: [TailnetRoute],
    within limit: Duration
  ) async throws(LinkError) -> (link: Link, at: String) {
    let addresses = ReachOrder.addresses(asked: address, kept: kept, routes: routes)
    let dial = dial
    let identity = identity
    guard addresses.count > 1 else {
      return (try await dial(address, macName, identity, key, limit), address)
    }
    let clock = clock
    return try await LinkDialer.race(
      addresses,
      within: limit,
      pause: { try await clock.sleep(for: $0) },
      dial: { address, left async throws(LinkError) in
        (try await dial(address, macName, identity, key, left), address)
      },
      lost: { $0.link.discard() }
    )
  }
}
