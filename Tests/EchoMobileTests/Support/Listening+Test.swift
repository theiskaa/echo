import Foundation

@testable import EchoMobile

extension Listening {
  /// A device that hears no language, and whose microphone Echo may not use.
  static let none = Listening(
    access: { .denied },
    ask: { false },
    language: { _ in nil },
    languages: { [] },
    isReady: { _ in false },
    prepare: { _ in },
    listen: { _ in Listen(heard: AsyncStream { $0.finish() }, finish: {}) },
    outputLosses: { 0 },
    rest: {}
  )
}
