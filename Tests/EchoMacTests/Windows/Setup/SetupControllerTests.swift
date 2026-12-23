import EchoFront
import EchoFrontTestSupport
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct SetupControllerTests {
  @Test("Later ends Setup as Done does, so it isn't back at the next launch, and only Done opens Echo's window")
  func ends() {
    for (choice, opensWindow) in [(SetupChoice.later, false), (.done, true)] {
      let preferences = Preferences(PreferenceStore.inMemory())
      var opened = false
      let setup = SetupController(handler: .bare(preferences), pairCode: {}, finished: { opened = true })
      #expect(!preferences.setupDone)
      setup.choose(choice)
      #expect(preferences.setupDone)
      #expect(opened == opensWindow)
    }
  }
}
