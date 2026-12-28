import EchoLink

/// Why a visit ended by itself.
public enum ViewerEnding: Equatable, Sendable {
  /// It didn't answer; `afterDrop` when it had let this one in, then two minutes of tries after a drop ran out.
  case cantReach(afterDrop: Bool)
  /// It didn't answer, and Tailscale is off on this device, so only a Mac on this network could have.
  case tailscaleOff
  /// It let this device in, which couldn't save it among its paired Macs, as each visit does.
  case unsaved
  /// The person there said no, or didn't answer in time.
  case notApproved
  /// The other Mac still knows this one, but this one lost its pairing: asking again can't help, removing it there
  /// can.
  case lostPairing
  /// The person there ended the session.
  case stopped
  /// Another account came in front there, and Echo shares only the account in front.
  case otherAccount
  /// The Mac at that address isn't the one paired: a clean install there, another account in front, or
  /// another Mac.
  case otherKey
  /// It runs another version of Echo: a newer one than this Mac's, or an older one.
  case otherVersion(newer: Bool)
  /// This Mac can't draw the picture.
  case cantDraw
  /// The person here said the codes differ, so nothing was shared.
  case codesDiffer
  /// The code scanned off the Mac is good no more: another device used it first, or it ran out. Asking again with it
  /// can't help; a new code can.
  case inviteSpent(used: Bool)
  /// The code scanned is for another Mac than the one paired where it says its Mac is, so nothing was dialled. Only
  /// forgetting the paired Mac, which is the person's to do, lets a code pair there.
  case otherMacPaired

  /// The ending for an error.
  ///
  /// - Parameter error: Why the link ended.
  public init(_ error: LinkError) {
    switch error {
    case .tailscaleOff:
      self = .tailscaleOff
    case .pairedMacsUnsaved:
      self = .unsaved
    // A Mac that ends a try before its welcome said no to nothing, as one closing for an update: that is a link that
    // went, as any drop. Only a no the person there gave is one.
    case .declined:
      self = .notApproved
    case .forgotten:
      self = .lostPairing
    case .inviteSpent(_, let used):
      self = .inviteSpent(used: used)
    case .otherMacPaired:
      self = .otherMacPaired
    case .otherKey:
      self = .otherKey
    case .otherVersion(let newer):
      self = .otherVersion(newer: newer)
    default:
      self = .cantReach(afterDrop: false)
    }
  }
}
