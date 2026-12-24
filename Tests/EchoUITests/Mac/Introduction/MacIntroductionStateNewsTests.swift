#if os(macOS)
  import Testing

  @testable import EchoUI

  struct MacIntroductionStateNewsTests {
    @Test("VoiceOver says what went wrong as it comes, on the page of permissions as on the last")
    func problem() {
      let warned = PreviewStates.macIntroductions.map(\.state)
        .filter { $0.problem != nil }
      #expect(warned.map(\.frame.step) == [.allow, .add])
      for page in warned {
        #expect(page.news.first == page.problem?.text)
      }
    }
  }
#endif
