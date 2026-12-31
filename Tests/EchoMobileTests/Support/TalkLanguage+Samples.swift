import Foundation

@testable import EchoMobile

extension TalkLanguage {
  /// English, the person's only language.
  static let english = english(isOnly: true)

  /// English, for a person with other languages or without.
  static func english(isOnly: Bool) -> TalkLanguage {
    TalkLanguage(id: "en-US", locale: Locale(identifier: "en_US"), name: "English", isOnly: isOnly)
  }
}
