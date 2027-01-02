import EchoLink
import EchoWire

/// The Mac a visit is to: where and how it was opened, and what the visit has learned of it since.
struct VisitOpened {
  /// Which visit it is, so a session's last updates never reach the next one: each Mac opened counts anew, and so
  /// does a visit that goes on past a pause, codes that differed or pairing again.
  var serial = 0
  /// The serial it was opened under, which a pause, codes that differed or pairing again keep: the same visit for as
  /// long as it is open.
  var opening = 0
  /// Its address, as the list of Macs has it.
  let address: String
  /// Where the last link that let this device in reached it, which a reconnect dials first; nil before one, once the
  /// person opens it again, and once the visit carries on after a pause, as this device may be on another network then.
  var answered: String?
  /// The name and key it was opened with, until a Mac lets this device in: a visit opened with no key to expect, as
  /// by an address no look saw a paired Mac answer at, is from then on that paired Mac's, under the name it gives
  /// itself, and a reconnect expects its key.
  var name: String
  var key: KeyHash?
  /// Whether the person typed the name or address it was opened by.
  let typed: Bool
  /// Whether the visit began with a scan of the code on the Mac's screen.
  let scanned: Bool
  /// The code scanned, which each dial carries until the Mac lets this device in or the pairing ends: kept past an
  /// ending only for a Mac nobody answered for, while the code can still be tried.
  var invite: Invite?
  /// How long ago the code was read.
  let codeAge: @Sendable () -> Duration

  /// The Mac, by what stays the same wherever a look finds it.
  var choiceID: String {
    ListedMac.choiceID(key: key, address: address)
  }
}
