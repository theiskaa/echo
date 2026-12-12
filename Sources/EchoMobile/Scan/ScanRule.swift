import EchoLink
import EchoWire

/// What a read means, from the text the camera read and the Macs this device is paired with. Pure. Text that isn't an
/// Echo code's line is not Echo's, and so is a code that names a host other than one label and `.local`, a route
/// outside the tailnet's ranges, or nowhere at all: none of them is ever dialled or opened. A code for a paired Mac
/// opens that Mac. So does a code for another key than the Mac paired at its host or its route: the visit expects the
/// paired key, so it ends saying the code is for a different Mac, with nothing dialled or remembered, as a code never
/// takes a paired Mac's place. Any other code pairs.
nonisolated enum ScanRule {
  /// What a read means.
  ///
  /// - Parameters:
  ///   - text: What the camera read.
  ///   - paired: The Macs this device is paired with.
  /// - Returns: What Echo does with it.
  static func read(_ text: String, paired: [PairedMac]) -> ScanRead {
    let invite: Invite
    do throws(WireError) {
      invite = try Invite(text: text)
    } catch WireError.otherVersion(let version) where version > UInt16(Invite.version) {
      return .newer
    } catch {
      return .notEcho
    }
    guard invite.address != nil else {
      return .notEcho
    }
    let macs = PairedMacs(paired)
    if let mac = macs.mac(with: invite.keyHash) ?? macs.other(at: invite) {
      return .open(mac, invite)
    }
    return .pair(invite)
  }
}
