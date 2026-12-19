@testable import EchoMobile

extension StageSystem {
  /// One that does nothing.
  static let inert = StageSystem(keepsScreenLit: { _ in }, beginTime: { _ in 0 }, endTime: { _ in })
}
