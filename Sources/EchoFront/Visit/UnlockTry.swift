/// Where typing the other Mac's password at its lock screen stands: ready for it, sent and waiting for the Mac to
/// unlock, or sent and the Mac still locked once the wait was over.
package enum UnlockTry: Equatable, Sendable {
  /// Nothing sent, or what was sent unlocked it.
  case ready
  /// Sent; the Mac hasn't unlocked yet.
  case sending
  /// Sent, and the Mac was still locked once the wait was over.
  case stillLocked
  /// Not sent: typed text can't carry it, as it is too long or holds a control character, such as a line break.
  case cantSend
}
