import EchoLink
import EchoWire

// Reaching the Mac and getting in.
extension ViewerSession {
  // Gets in on the link, pairing the first time, and shows the Mac until the link ends or it hands over to a standby,
  // held in ``inHand``. `address` is where the visit asked to open the Mac; the link says where it was reached.
  func visit(
    _ link: Link,
    at address: String,
    called macName: String,
    invite: Invite?,
    afterHandover: Bool,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async throws(LinkError) {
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
      device: device,
      knowsMac: known,
      invite: invite,
      asking: { report(.asking) },
      pause: { try await clock.sleep(for: $0) },
      confirm: { code in
        report(.comparing(code))
        return await confirm(code)
      }
    )
    routes = stored?.routes ?? invite?.route.map { [$0] } ?? []
    // The Mac is remembered where its link was reached, a standby's too, never an address asked that didn't answer;
    // one reached at a route, as away from its network, where it is kept, else where it was asked, so its own
    // network's name isn't lost.
    let reachedAt = link.dialledAt ?? address
    let atRoute = routes.contains { $0.matches(reachedAt) }
    let kept = atRoute ? stored?.address ?? address : reachedAt
    // A Mac forgotten here while its welcome was on the way stays forgotten: the link ends as for a pairing lost.
    let remembered = PairedMac(name: hostName, address: kept, key: link.peer, mayConnectHere: false)
    let isKept: Bool
    do throws(LinkError) {
      isKept = try await store.remember(remembered, openedBefore: stored?.address != nil)
    } catch {
      Log.viewing.error("Not connected: \(String(describing: error), privacy: .public)")
      throw error
    }
    guard isKept else {
      throw .forgotten(hostName)
    }
    Log.viewing.notice("Connected")
    if afterHandover {
      // Anything queued before was meant for the silent link or typed over the paused picture, and goes nowhere.
      letGoes.withLock { $0.handedOver() }
      outbox.replaceWaiting(with: .letGo(LetGo()))
    }
    try await run(link, name: hostName) { limit async throws(LinkError) in
      // A standby is dialled where this link was reached, a route that won too, then where the Mac is kept, then at
      // its route.
      try await self.reach(
        reachedAt,
        called: macName,
        expecting: link.peer,
        kept: kept,
        routes: self.routes,
        within: limit
      )
    }
  }

  // Dials the Mac where it last answered, if it has, then at `address`, then where it is kept and at its route, each a
  // head start after the one before, so one listed at an address gone stale, or that left this network, is still
  // reached; the link notes the address that reached it. A dial with no key is given no other address and never raced,
  // as the first to answer would be the one paired; a scanned Mac's dial has the code's key, so it is raced before it
  // is paired.
  func reach(
    _ address: String,
    called macName: String,
    expecting key: KeyHash?,
    answered: String? = nil,
    kept: String? = nil,
    routes: [TailnetRoute],
    within limit: Duration
  ) async throws(LinkError) -> Link {
    let addresses = ReachOrder.addresses(answered: answered, asked: address, kept: kept, routes: routes)
    let dial = dial
    let identity = identity
    let dialAt = { @Sendable (address: String, left: Duration) async throws(LinkError) -> Link in
      var link = try await dial(address, macName, identity, key, left)
      link.dialledAt = address
      return link
    }
    guard addresses.count > 1 else {
      return try await dialAt(address, limit)
    }
    let clock = clock
    return try await LinkDialer.race(
      addresses,
      within: limit,
      pause: { try await clock.sleep(for: $0) },
      dial: dialAt,
      lost: { $0.discard() }
    )
  }
}
