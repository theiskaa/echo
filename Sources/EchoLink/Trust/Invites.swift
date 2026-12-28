import CryptoKit
import EchoWire
import Foundation

/// The invites a shared Mac holds: each good once, for a minute from when it first showed. Using one ends the others,
/// and the one used is kept until its minute ends, so a second proof for it is told apart from a proof for none. The
/// device that used it may use it again in that minute, as one that left Echo while the person here was asked does.
public struct Invites: Sendable {
  private struct Held {
    // A key, never bytes or text: nothing that describes or dumps it shows the secret.
    let secret: SymmetricKey
    let until: Duration
    var usedBy: KeyHash?
  }

  /// How long an invite is good from when it first shows: a photo of it is stale within a minute, and one read in its
  /// last second on screen still reaches the Mac over the tailnet.
  public static let lasting = Duration.seconds(60)

  private var good: [Held] = []
  private var used: [Held] = []

  /// Holds no invite.
  public init() {}

  /// Holds a new invite good from now, beside those shown before it.
  ///
  /// - Parameters:
  ///   - secret: The invite's secret.
  ///   - now: The time on the clock every call here is given.
  public mutating func show(_ secret: Data, at now: Duration) {
    good.removeAll { $0.until <= now }
    used.removeAll { $0.until <= now }
    good.append(Held(secret: SymmetricKey(data: secret), until: now + Self.lasting))
  }

  /// Whether a proof matches an invite still good, changing nothing.
  ///
  /// - Parameters:
  ///   - proof: The proof a viewer sent.
  ///   - mac: This Mac's key hash, as the handshake proved it.
  ///   - viewer: The viewer's key hash, as the handshake proved it.
  ///   - now: The time on the clock.
  /// - Returns: Nil when it does; else whether its invite was used, or ran out or was never shown.
  public func check(_ proof: PairingBytes, mac: KeyHash, viewer: KeyHash, at now: Duration) -> InviteSpent? {
    var copy = self
    return copy.spend(proof, mac: mac, viewer: viewer, at: now)
  }

  /// Uses the invite a proof matches: it is good for no other viewer from now, and no other invite is good.
  ///
  /// - Parameters:
  ///   - proof: The proof a viewer sent.
  ///   - mac: This Mac's key hash, as the handshake proved it.
  ///   - viewer: The viewer's key hash, as the handshake proved it.
  ///   - now: The time on the clock.
  /// - Returns: Nil when it was good until now; else whether its invite was used, or ran out or was never shown.
  public mutating func spend(_ proof: PairingBytes, mac: KeyHash, viewer: KeyHash, at now: Duration) -> InviteSpent? {
    let matches = { (held: Held) in
      now < held.until && InviteProof.matches(proof, secret: held.secret, mac: mac, viewer: viewer)
    }
    if let held = used.first(where: matches) {
      return held.usedBy == viewer ? nil : .used
    }
    guard var spent = good.first(where: matches) else {
      return .ranOut
    }
    good = []
    spent.usedBy = viewer
    used.append(spent)
    return nil
  }

  /// Ends every invite, as when the code stops showing: none is good from now, and no secret is held, a used one's
  /// neither.
  public mutating func end() {
    good = []
    used = []
  }
}
