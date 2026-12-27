import AppKit
import CoreGraphics

/// Tells whether this Mac's screen is locked: at once, and on every change, from the distributed notifications macOS
/// posts for it. They are taken even while Echo isn't the active app, which AppKit would otherwise hold back. Another
/// account coming in front counts as away, from the moment this one's session gives way, or from the start when it
/// already had, whether or not the screen locked first, until it is back in front; only this account's own lock screen
/// in front counts as locked.
public final class LockWatch: NSObject, Sendable {
  /// This account's session as read now: whether its screen is locked, and whether it is the one in front.
  typealias Session = (locked: Bool, inFront: Bool)

  // Set once; the notification center calls in on its own thread.
  private let changed: @Sendable (ScreenLock) -> Void
  private let read: @Sendable () -> Session

  /// Starts watching; `changed` is called with the current state first.
  ///
  /// - Parameters:
  ///   - read: Reads this account's session now.
  ///   - changed: Called with how the screen stands, on no particular thread.
  init(
    reading read: @escaping @Sendable () -> Session = { LockWatch.now },
    _ changed: @escaping @Sendable (ScreenLock) -> Void
  ) {
    self.changed = changed
    self.read = read
    super.init()
    let center = DistributedNotificationCenter.default()
    for (name, selector) in [
      ("com.apple.screenIsLocked", #selector(screenLocked)), ("com.apple.screenIsUnlocked", #selector(screenUnlocked)),
    ] {
      center.addObserver(
        self,
        selector: selector,
        name: .init(name),
        object: nil,
        suspensionBehavior: .deliverImmediately
      )
    }
    let workspace = NSWorkspace.shared.notificationCenter
    workspace.addObserver(
      self,
      selector: #selector(sessionLeft),
      name: NSWorkspace.sessionDidResignActiveNotification,
      object: nil
    )
    workspace.addObserver(
      self,
      selector: #selector(sessionBack),
      name: NSWorkspace.sessionDidBecomeActiveNotification,
      object: nil
    )
    changed(.reading(read()))
  }

  /// Stops watching.
  func stop() {
    DistributedNotificationCenter.default()
      .removeObserver(self)
    NSWorkspace.shared.notificationCenter
      .removeObserver(self)
  }

  @objc func sessionLeft() {
    changed(.away)
  }

  // Back in front, as the session says it is now; a read that says otherwise stays away.
  @objc func sessionBack() {
    changed(.reading(read()))
  }

  // Locked at once, as the session read may not say so yet: at this account's own lock screen only while it is in
  // front.
  @objc func screenLocked() {
    changed(read().inFront ? .locked : .away)
  }

  // An unlock while another account is in front leaves this one away: its session coming back says when it isn't.
  @objc func screenUnlocked() {
    changed(read().inFront ? .unlocked : .away)
  }

  /// How this Mac's screen stands: now, then on every change, for as long as it is read.
  static var changes: AsyncStream<ScreenLock> {
    let (changes, report) = AsyncStream<ScreenLock>.makeStream()
    let watch = LockWatch { report.yield($0) }
    report.onTermination = { _ in watch.stop() }
    return changes
  }

  /// This account's session now: not in front when it can't be read, so what only an unlocked screen allows stays
  /// closed then.
  static var now: Session {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    return (
      locked: session?["CGSSessionScreenIsLocked"] as? Bool ?? false,
      inFront: session?[kCGSessionOnConsoleKey as String] as? Bool ?? false
    )
  }

  /// Whether this Mac's screen is locked now.
  public static var isLocked: Bool {
    now.locked
  }

  /// Whether this Mac's screen reads as unlocked with this account's session in front: false when the session can't be
  /// read, so what only an unlocked screen allows stays closed then.
  static var isUnlockedHere: Bool {
    let session = now
    return !session.locked && session.inFront
  }

  /// Whether this account's session is the one in front, rather than another account's after a switch of users: in
  /// front when the session can't be read, as a Mac taken to be behind doesn't share until a switch says otherwise.
  public static var isOnConsole: Bool {
    guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else {
      return true
    }
    return session[kCGSessionOnConsoleKey as String] as? Bool ?? false
  }
}
