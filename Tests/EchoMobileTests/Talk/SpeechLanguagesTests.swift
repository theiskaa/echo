import Foundation
import Testing

@testable import EchoMobile

/// How the language Echo hears is named, and when the screen has to name it.
struct SpeechLanguagesTests {
  @Test("a language is named without its country, and English of two countries is a person's only language")
  func named() {
    let american = Locale(identifier: "en_US")
    let one = SpeechLanguages.named(american, among: ["en-US", "en-GB"], in: american)
    #expect(one == TalkLanguage(locale: american, name: "English", isOnly: true))
    let second = SpeechLanguages.named(american, among: ["ka-GE", "en-US"], in: Locale(identifier: "de_DE"))
    #expect(second == TalkLanguage(locale: american, name: "Englisch", isOnly: false))
  }
}
