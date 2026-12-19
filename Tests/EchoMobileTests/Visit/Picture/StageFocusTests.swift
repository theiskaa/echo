import Testing

@testable import EchoMobile

struct StageFocusTests {
  private static let app = "UIWindowSceneSessionRoleApplication"
  private static let keyboard = "UIWindowSceneSessionRoleKeyboard"

  @Test("the stage's own window being key has the keys")
  func ownKey() {
    #expect(StageFocus.has(windowIsKey: true, role: Self.app, others: []))
    #expect(StageFocus.has(windowIsKey: true, role: Self.app, others: [(Self.app, true, true)]))
  }

  @Test("another window of its own scene taking the key, as a system window does, leaves the stage the keys")
  func ownSceneKeeps() {
    #expect(StageFocus.has(windowIsKey: false, role: Self.app, others: []))
  }

  @Test("a keyboard scene holding the key keeps control")
  func keyboardSceneKeeps() {
    #expect(StageFocus.has(windowIsKey: false, role: Self.app, others: [(Self.keyboard, true, true)]))
  }

  @Test("another of the app's scenes in front with the key takes them")
  func otherSceneTakes() {
    let others: [StageFocus.Scene] = [(Self.keyboard, true, true), (Self.app, true, true)]
    #expect(!StageFocus.has(windowIsKey: false, role: Self.app, others: others))
  }

  @Test("another of the app's scenes with the key but not in front takes nothing")
  func inactiveSceneKeeps() {
    #expect(StageFocus.has(windowIsKey: false, role: Self.app, others: [(Self.app, false, true)]))
  }

  @Test("another of the app's scenes in front without the key takes nothing")
  func keylessSceneKeeps() {
    #expect(StageFocus.has(windowIsKey: false, role: Self.app, others: [(Self.app, true, false)]))
  }
}
