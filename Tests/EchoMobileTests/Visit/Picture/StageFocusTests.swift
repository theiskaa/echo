import Testing

@testable import EchoMobile

struct StageFocusTests {
  @Test("the stage's own window being key has the keys")
  func ownKey() {
    #expect(StageFocus.has(windowIsKey: true, otherSceneHasKey: false))
    #expect(StageFocus.has(windowIsKey: true, otherSceneHasKey: true))
  }

  @Test("another window of its own scene taking the key, as a system window does, leaves the stage the keys")
  func ownSceneKeeps() {
    #expect(StageFocus.has(windowIsKey: false, otherSceneHasKey: false))
  }

  @Test("another of the app's scenes in front with the key takes them")
  func otherSceneTakes() {
    #expect(!StageFocus.has(windowIsKey: false, otherSceneHasKey: true))
  }
}
