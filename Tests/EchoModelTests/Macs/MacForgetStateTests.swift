import Testing

@testable import EchoModel

struct MacForgetStateTests {
  @Test("a question stands while its Mac can still be forgotten the same way, whatever it says by then, and not after")
  func isOffered() {
    let asked = Self.forget(.forgetOpened("work"), detail: "Its picture is left first.")
    let wordsChanged = Self.forget(.forgetOpened("work"), detail: "")
    let studio = Self.forget(.forgetOpened("studio"), detail: asked.detail)
    #expect(asked.isOffered(in: [studio, wordsChanged]))
    #expect(!asked.isOffered(in: [studio, Self.forget(.forget("work"), detail: asked.detail)]))
  }

  private static func forget(_ event: SettingsEvent, detail: String) -> MacForgetState {
    MacForgetState(title: "Forget…", question: "Forget?", detail: detail, confirm: "Forget", event: event)
  }
}
