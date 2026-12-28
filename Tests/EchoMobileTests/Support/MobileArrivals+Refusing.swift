import EchoLink

@testable import EchoMobile

extension MobileArrivals {
  /// Nowhere to arrive: every transfer is refused, and nothing is written.
  static let refusing = MobileArrivals { _ in .refusing }
}
