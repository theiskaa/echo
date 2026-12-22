import EchoLink
import EchoWire
import Foundation

extension HostService {
  /// A new invite, for a code this Mac shows from now: good once, for a minute, until ``endInvites()``, the screen
  /// locking or sharing turning off ends it. Those shown before it stay good for their own minute.
  ///
  /// It carries this Mac's local host name and its address in the tailnet, waiting on Tailscale's answer for as long
  /// as a session does; without one it carries no route.
  ///
  /// - Returns: The invite; or nil when this Mac has neither a local host name nor a route, so a code would say
  ///   nowhere to dial, once sharing is being turned off or this Mac keeps too much to let a Mac in, or when the task
  ///   asking was cancelled.
  public func newInvite() async -> Invite? {
    let routes = await tailnetAnswer()?.routes ?? []
    // Asked for by a code that stopped showing meanwhile: nothing is held good for it.
    guard !sharingStops, !full.hasEnded, !Task.isCancelled else {
      return nil
    }
    var generator = SystemRandomNumberGenerator()
    let secret = Data(Self.secretBytes.map { _ in UInt8.random(in: .min ... .max, using: &generator) })
    let key = identity.keyHash.bytes
    let route = ReachOrder.address(routes)
    // A local host name a code can't carry is left out, as the route still reaches this Mac.
    let invite =
      Invite(key: key, secret: secret, name: name, host: advert?.host, route: route)
      ?? Invite(key: key, secret: secret, name: name, host: nil, route: route)
    guard let invite, invite.address != nil else {
      return nil
    }
    invites.show(secret, at: elapsed())
    watchLock()
    return invite
  }

  /// Ends every invite, as when the code stops showing: none is good from now, and a device that scanned one and
  /// waits for the person is told no.
  public func endInvites() {
    invites.end()
    scanned = nil
    lockWatch?.cancel()
    lockWatch = nil
    if let waiting, waiting.request.code == nil {
      answer(false)
    }
  }

  func watchLock() {
    guard lockWatch == nil else {
      return
    }
    let locks = machine.locks()
    // Unstructured: watches the lock while invites may be good; cancelled as they end.
    lockWatch = Task { [weak self] in
      for await lock in locks where lock.isLocked {
        await self?.endInvites()
      }
    }
  }
}
