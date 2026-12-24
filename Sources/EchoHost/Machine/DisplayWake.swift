import IOKit.pwr_mgt

/// Wakes this Mac's display as a person's touch would: a lock screen with its display asleep rejects a password typed
/// into it, as Sill's testers found with an external monitor off, so it is woken as a device may unlock it.
enum DisplayWake {
  /// Wakes the display now, if it sleeps; the session's own activity keeps it awake after.
  static func now() {
    var assertion = IOPMAssertionID(0)
    // Unsafe: the pointer to `assertion` lives only for the call, which writes one ID through it.
    let woken = unsafe IOPMAssertionDeclareUserActivity(
      "A device connected with Echo is unlocking this Mac" as CFString,
      kIOPMUserActiveLocal,
      &assertion
    )
    if woken == kIOReturnSuccess {
      IOPMAssertionRelease(assertion)
    } else {
      Log.sharing.error("The display couldn't be woken for unlocking: \(woken, privacy: .public)")
    }
  }
}
