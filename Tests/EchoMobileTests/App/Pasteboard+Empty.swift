@testable import EchoMobile

extension Pasteboard {
  /// A clipboard that holds nothing and keeps nothing.
  static let empty = Pasteboard(
    changeCount: { 0 },
    isPrivate: { false },
    hasText: { false },
    text: { nil },
    put: { _ in }
  )
}
