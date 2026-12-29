import Foundation
import Testing

@testable import EchoMobile

struct TalkPresenterTests {
  private func state(_ change: (inout Talk) -> Void, isOnly: Bool = true) -> String? {
    var talk = Talk()
    change(&talk)
    let language = TalkLanguage(locale: Locale(identifier: "en_US"), name: "English", isOnly: isOnly)
    return TalkPresenter.state(talk, language: language)
      .map(\.placeholder)
  }

  @Test("it says to speak only once the microphone is open, and names the language to a person with more than one")
  func placeholder() {
    #expect(state { _ in } == nil)
    #expect(state { $0.begin() } == "Getting ready…")
    let open: (inout Talk) -> Void = {
      $0.begin()
      $0.opened()
    }
    #expect(state(open) == "Listening…")
    #expect(state(open, isOnly: false) == "Listening in English…")
  }

  @Test("the words stand to the side the language heard is read from, whichever way the app's own go")
  func side() {
    var talk = Talk()
    talk.begin()
    let sides = ["en_US", "ar_SA", "he_IL"].map { name in
      let language = TalkLanguage(locale: Locale(identifier: name), name: name, isOnly: true)
      return TalkPresenter.state(talk, language: language)?.isRightToLeft
    }
    #expect(sides == [false, true, true])
  }
}
