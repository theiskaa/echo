/// This Mac's lid, and what would keep it awake closed. macOS sleeps a Mac whose lid is closed within seconds of any
/// wake unless a display and power are both plugged in, or sleep is turned off (`pmset disablesleep 1`), turning its
/// screen off and locking it as it does: measured on issBook, a password typed from a phone unlocked it, and it locked
/// again 1.5 s later as its 10 s grace ran out. With sleep turned off, isswork stayed awake closed and its picture went
/// on. Pure.
struct LidState: Equatable, Sendable {
  /// Whether the lid is closed.
  var lidClosed = false
  /// Whether a display other than the built-in one is connected.
  var otherDisplay = false
  /// Whether the Mac runs on its power adapter.
  var onPower = false
  /// Whether sleep is turned off, which keeps the Mac awake with its lid closed.
  var sleepOff = false

  /// Whether the lid is closed with nothing keeping the Mac awake: it can't be seen or unlocked from a viewer then.
  var closed: Bool {
    lidClosed && !sleepOff && !(otherDisplay && onPower)
  }
}
