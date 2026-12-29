import Foundation
import Testing

@testable import EchoMobile

/// How the language Echo hears is named, and when the screen has to name it.
struct SpeechLanguagesTests {
  @Test("a language is named without its country, and English of two countries is a person's only language")
  func named() {
    let american = Locale(identifier: "en_US")
    let one = SpeechLanguages.named("en-US", as: american, among: ["en-US", "en-GB"], in: american)
    #expect(one == .english)
    let german = Locale(identifier: "de_DE")
    let second = SpeechLanguages.named("en-US", as: american, among: ["ka-GE", "en-US"], in: german)
    #expect(second == TalkLanguage(id: "en-US", locale: american, name: "Englisch", isOnly: false))
  }

  @Test("the language the person chose is tried first, unless they prefer it no longer")
  func chosenFirst() {
    let preferred = ["en-US", "nb-NO", "ar-SA"]
    #expect(SpeechLanguages.order(preferred, chosen: nil) == preferred)
    #expect(SpeechLanguages.order(preferred, chosen: "nb-NO") == ["nb-NO", "en-US", "ar-SA"])
    #expect(SpeechLanguages.order(preferred, chosen: "fr-FR") == preferred)
  }

  @Test("to choose from, English of two countries is named with each country, and a language of one without")
  func toldApart() {
    let own = Locale(identifier: "en_US")
    let ids = ["en-US", "en-GB", "tr-TR"]
    let languages = ids.map { SpeechLanguages.named($0, as: Locale(identifier: $0), among: ids, in: own) }
    let names = SpeechLanguages.toldApart(languages, in: own)
      .map(\.name)
    #expect(names == ["English (United States)", "English (United Kingdom)", "Turkish"])
  }
}
