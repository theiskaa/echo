import Testing

@testable import EchoApp

@MainActor
struct UpdatePhaseTests {
  @Test("the card must be seen with the window closed only for a failure that can't be put away")
  func mustShow() {
    let release = UpdateRelease.fixture()
    #expect(UpdatePhase.failed(.unstopped, release).mustShow)
    #expect(!UpdatePhase.failed(.network, release).mustShow)
    #expect(!UpdatePhase.failed(.restore, nil).mustShow)
    #expect(!UpdatePhase.waiting(.sessions).mustShow)
    #expect(!UpdatePhase.available(release).mustShow)
  }
}
