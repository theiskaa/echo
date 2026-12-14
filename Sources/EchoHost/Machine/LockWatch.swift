import AppKit
import CoreGraphics

/// Tells whether this Mac's screen is locked: at once, and on every change, from the distributed notifications macOS
/// posts for it. They are taken even while Echo isn't the active app, which AppKit would otherwise hold back. Another
/// account coming in front counts as locked too, from the moment this one's session gives way, whether or not the
/// screen locked first, until it is back in front.
public final class LockWatch: NSObject, @unchecked Sendable {
  // Unchecked: `changed` is set once, and the notification center calls in on its own thread.
  private let changed: @Sendable (Bool) -> Void

  /// Starts watching; `changed` is called with the current state first.
  ///
  /// - Parameter changed: Called with true when the screen is locked, false when it isn't, on no particular thread.
  init(_ changed: @escaping @Sendable (Bool) -> Void) {
    self.changed = changed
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
    changed(Self.isLocked)
  }

  /// Stops watching.
  func stop() {
    DistributedNotificationCenter.default()
      .removeObserver(self)
    NSWorkspace.shared.notificationCenter
      .removeObserver(self)
  }

  @objc private func sessionLeft() {
    changed(true)
  }

  @objc private func sessionBack() {
    changed(Self.isLocked)
  }

  @objc private func screenLocked() {
    changed(true)
  }

  @objc private func screenUnlocked() {
    changed(false)
  }

  /// Whether this Mac's screen is locked: now, then on every change, for as long as it is read.
  static var changes: AsyncStream<Bool> {
    let (changes, report) = AsyncStream<Bool>.makeStream()
    let watch = LockWatch { report.yield($0) }
    report.onTermination = { _ in watch.stop() }
    return changes
  }

  /// Whether this Mac's screen is locked now.
  public static var isLocked: Bool {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
  }

  /// Whether this Mac's screen reads as unlocked with this account's session in front: false when the session can't be
  /// read, so what only an unlocked screen allows stays closed then.
  static var isUnlockedHere: Bool {
    guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else {
      return false
    }
    let locked = session["CGSSessionScreenIsLocked"] as? Bool ?? false
    let inFront = session[kCGSessionOnConsoleKey as String] as? Bool ?? false
    return !locked && inFront
  }

  /// Whether this account's session is the one in front, rather than another account's after a switch of users.
  public static var isOnConsole: Bool {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    return session?[kCGSessionOnConsoleKey as String] as? Bool ?? false
  }
}
