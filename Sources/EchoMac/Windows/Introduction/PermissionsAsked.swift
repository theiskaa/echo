import EchoUI
import Foundation

/// The permissions asked for on the introduction's page of them, by the person or by the guide as it goes on by itself:
/// each from the ask until it is on or the person leaves the page. It says which one the page is on, and which asks
/// count. Pure.
struct PermissionsAsked: Equatable {
  /// How long after an ask the same one again is the second click of a double one: as long as new buttons at a page's
  /// foot take no press.
  static let doubleClick: TimeInterval = 0.4

  /// Those still waited for, the one asked for last at the end.
  private(set) var waiting: [Permission] = []
  // When the person last asked.
  private var pressed: Date?

  /// The person asked for one, by the main button or its row.
  ///
  /// - Parameters:
  ///   - permission: The permission.
  ///   - now: When they did.
  /// - Returns: Whether to open the guide on it: a double click's second click would only start it over.
  mutating func ask(for permission: Permission, at now: Date) -> Bool {
    if waiting.last == permission, let pressed, case 0..<Self.doubleClick = now.timeIntervalSince(pressed) {
      return false
    }
    note(permission)
    pressed = now
    return true
  }

  /// Takes in where the page and the guide are now, and forgets what is no longer waited for.
  ///
  /// - Parameters:
  ///   - step: The introduction's page now; nil while none shows.
  ///   - guided: The permission the guide is on, which it asked for whoever opened it; nil while it is closed.
  ///   - allowed: The permissions that are on.
  mutating func follow(on step: IntroductionStep?, guided: Permission?, allowed: Set<Permission>) {
    guard step == .allow else {
      self = PermissionsAsked()
      return
    }
    if let guided {
      note(guided)
    }
    waiting.removeAll(where: allowed.contains)
  }

  /// The permission the page is on: the one last asked for, else the first in order.
  ///
  /// - Parameter left: Those still off, in the order they are done.
  /// - Returns: The permission; nil once none is left.
  func present(of left: [Permission]) -> Permission? {
    waiting.last(where: left.contains) ?? left.first
  }

  private mutating func note(_ permission: Permission) {
    waiting.removeAll { $0 == permission }
    waiting.append(permission)
  }
}
