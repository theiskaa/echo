import EchoUI
import Testing

@testable import EchoMobile

struct FullScreenChoiceTests {
  @Test("a side given what the other brings trades with it, so the two never bring the same")
  func trades() {
    var choice = FullScreenChoice()
    choice.set(.tools, at: .leading)
    #expect(choice.leading == .tools && choice.trailing == .keys)
    choice.set(.talk, at: .trailing)
    #expect(choice.leading == .tools && choice.trailing == .talk)
    choice.set(.tools, at: .trailing)
    #expect(choice.leading == .talk && choice.trailing == .tools)
  }

  @Test("two sides kept as the same start as they do for everyone, so a way out always comes in")
  func same() {
    #expect(FullScreenChoice(leading: .nothing, trailing: .nothing) == FullScreenChoice())
  }
}
