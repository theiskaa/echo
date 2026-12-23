import EchoUI

/// The permissions the person asked for on the introduction's page of them, whose rows then say that Echo waits. Each
/// is remembered from the press until it is on or the person leaves the page. Pure.
struct PermissionsAsked: Equatable {
  /// Those still waited for.
  private(set) var waiting: Set<Permission> = []

  /// The person pressed the button that asks for one.
  ///
  /// - Parameter permission: The permission; nil for none known.
  mutating func ask(for permission: Permission?) {
    if let permission {
      waiting.insert(permission)
    }
  }

  /// Forgets what is no longer waited for.
  ///
  /// - Parameters:
  ///   - step: The introduction's page now; nil while none shows.
  ///   - allowed: The permissions that are on.
  mutating func follow(on step: IntroductionStep?, allowed: Set<Permission>) {
    waiting = step == .allow ? waiting.subtracting(allowed) : []
  }
}
