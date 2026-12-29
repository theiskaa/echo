import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct TalkLanguageListTests {
  @Test("the languages are read only once asked for, as Settings opens")
  func readsAsAsked() async {
    let norwegian = TalkLanguage(id: "nb-NO", locale: Locale(identifier: "nb_NO"), name: "Norwegian", isOnly: false)
    var listening = Listening.none
    listening.languages = { [norwegian] }
    let list = TalkLanguageList(listening)
    #expect(list.languages.isEmpty)
    list.read()
    await untilObserved { list.languages == [norwegian] }
  }
}
