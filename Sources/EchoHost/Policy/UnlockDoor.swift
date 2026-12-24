/// Whether a viewer's password reaches this Mac's lock screen now: only while this account's own lock screen is in
/// front, the person here lets this viewer unlock it, it may control this Mac and its session takes input, not while it
/// waits for the session it replaced to let go, as a password sent then would be dropped; never for another account,
/// nor while the lid is closed with nothing keeping the Mac awake, as it sleeps and locks again within seconds, or not
/// yet read, so a session begun with it closed never wakes the display. What the viewer is told follows it while the
/// screen is locked, from the first time it opens. Pure.
struct UnlockDoor: Equatable, Sendable {
  /// Whether the screen is locked, by this account's lock screen or another account in front.
  var locked = false
  /// Whether this account's own lock screen is in front.
  var atLockScreen = false
  /// Whether the person here lets this viewer unlock this Mac.
  var granted = false
  /// Whether this viewer may control this Mac now.
  var controls = false
  /// Whether its session takes input: not while it waits for the session it replaced to let go.
  var taking = true
  /// Whether the lid is closed with nothing keeping this Mac awake (``LidState``); nil until read.
  var lidClosed: Bool?
  // What the viewer was told while this lock lasts; nil until it opened in it.
  private var told: Bool?

  /// Whether the viewer's password reaches the lock screen.
  var isOpen: Bool {
    locked && atLockScreen && granted && controls && taking && lidClosed == false
  }

  /// What the viewer is told now, if anything changed for it: whether it may unlock this Mac, only while locked, and
  /// only once it opened in this lock. An unlock tells it nothing here, as the unlock's notice ends it there.
  ///
  /// - Returns: Whether it may now; nil when it hears nothing new.
  mutating func news() -> Bool? {
    guard locked else {
      told = nil
      return nil
    }
    let open = isOpen
    guard open != (told ?? false) else {
      return nil
    }
    told = open
    return open
  }
}
