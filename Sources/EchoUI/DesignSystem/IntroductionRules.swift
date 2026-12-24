import SwiftUI

/// Whose measures an introduction page follows, so either's are tested and drawn in a preview on the other.
enum IntroductionRules: Equatable, Sendable {
  /// The Mac's: one box in the middle of its window.
  case mac
  /// iOS's: worked out from the room, whichever device it is on.
  case mobile

  /// Those of the system Echo is built for.
  static let here = Platform.pick(mac: IntroductionRules.mac, mobile: .mobile)

  /// The value that is these rules'.
  ///
  /// - Parameters:
  ///   - mac: The Mac's.
  ///   - mobile: iOS's.
  /// - Returns: One of the two.
  func pick<Value>(mac: Value, mobile: Value) -> Value {
    switch self {
    case .mac: mac
    case .mobile: mobile
    }
  }
}
