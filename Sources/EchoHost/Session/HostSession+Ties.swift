import EchoLink
import EchoWire

extension HostSession {
  /// What ties a session to the service that runs it: how it is ended from here, what the service hears of it, and
  /// what it is given of the sessions before and after it.
  struct Ties: Sendable {
    /// Says when and how this Mac ends the session (Stop, Forget, a newer session, sharing off), a goodbye when it
    /// finishes without saying: input stops for good, and the viewer is told on lanes still open, for at most
    /// ``HostSession/goodbye``; the picture stops alongside, never waiting on it, or, handing over, is left to
    /// ``retire`` for the same viewer's next session.
    let ended: AsyncStream<Closing>
    /// Returns once the session this one replaced has let go of everything; nil when it replaced none.
    let after: (@Sendable () async -> Void)?
    /// How far the copies here went to this viewer in its last session, as a clipboard's change count, asked once
    /// that session let go of everything; nil when what is on the clipboard now was never for it.
    var copiesSeen: @Sendable () async -> Int? = { nil }
    /// What becomes of the picture when the session ends without stopping it: stopped, or kept a moment for the same
    /// viewer coming back.
    let retire: @Sendable (Capturing) async -> Void
    /// Hears each notice the session sends but the goodbye, once sent, so the shared Mac can say what it can't give.
    let told: @Sendable (Notice) async -> Void
    /// Told what arrived, for the banner: the first item's name and how many were dropped together.
    let arrived: @Sendable (String, Int) async -> Void
    /// Told what the viewer fetched, for the banner: the first item's name and how many were copied together.
    let sent: @Sendable (String, Int) async -> Void
    /// This Mac's routes into the tailnet, told to the viewer once, as soon as they come, read as they are sent; nil
    /// when it has none to ask for, and the call's nil when the viewer may no longer hear them or Tailscale gave none,
    /// after which the tailnet's Macs aren't asked for either.
    let routes: (@Sendable () async -> [TailnetRoute]?)?
    /// This Mac's own user's other Macs on the tailnet, told once to a viewer that asks after the routes went, read as
    /// they are sent; nil when it has none to ask for, and the call's nil when the viewer may no longer hear them or
    /// Tailscale gave none.
    let tailnetMacs: (@Sendable () async -> [TailnetMac]?)?
    /// Whether the person here lets this viewer control the Mac, or only watch.
    let controlGrant: Grant
    /// Whether the person here lets this viewer hear the Mac, which the service withdraws the moment the session must
    /// stop, before it waits on anything.
    let soundGrant: SoundGrant
    /// Whether the person here lets this viewer unlock this Mac from its lock screen, which the service withdraws the
    /// moment the session must stop.
    var unlockGrant = Grant(false)
  }
}
