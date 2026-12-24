import SwiftUI

/// Lays the window out at once rather than as its next frame is drawn, which only the front end can ask of the system.
/// Two are the same where they have the same name, so nothing is drawn again for a new but equal one.
public struct LayoutNow: Equatable, Sendable {
  /// What lays it out, which two are the same by.
  let name: String
  let layOut: @MainActor @Sendable () -> Void

  /// Lays nothing out.
  public static let none = LayoutNow(name: "none") {}

  /// Creates it.
  ///
  /// - Parameters:
  ///   - name: What lays the window out.
  ///   - layOut: Lays it out.
  public init(name: String, layOut: @escaping @MainActor @Sendable () -> Void) {
    self.name = name
    self.layOut = layOut
  }

  /// Lays the window out.
  @MainActor func callAsFunction() {
    layOut()
  }

  /// Whether the same lays the window out in both.
  public static func == (lhs: LayoutNow, rhs: LayoutNow) -> Bool {
    lhs.name == rhs.name
  }
}
