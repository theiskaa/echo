import Testing

@testable import EchoHost

struct LatestAskedTests {
  @Test("a setting asked for before another and taken after it never takes its place")
  func olderAnswerLate() {
    var setting = LatestAsked("start")
    let first = setting.ask()
    let second = setting.ask()
    setting.answered("second", asked: second)
    setting.answered("first", asked: first)
    #expect(setting.value == "second")
  }

  @Test("each setting taken in the order asked holds until the next")
  func inOrder() {
    var setting = LatestAsked("start")
    #expect(setting.value == "start")
    setting.answered("first", asked: setting.ask())
    #expect(setting.value == "first")
    setting.answered("second", asked: setting.ask())
    #expect(setting.value == "second")
  }
}
