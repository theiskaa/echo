import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct MobileChoiceTests {
  @Test("a choice reads back as the scene kept it")
  func readsBack() {
    let choices = [
      MobileChoice(),
      MobileChoice(chosen: .add, front: .page),
      MobileChoice(chosen: .mac(choiceID: "key cGFpcmVk IHdpdGggc3BhY2Vz"), front: .list),
      MobileChoice(chosen: .mac(choiceID: "studio.example.ts.net"), front: .page),
    ]
    for choice in choices {
      #expect(MobileChoice(rawValue: choice.rawValue) == choice)
    }
  }

  @Test("text that is no choice reads as none")
  func otherTextIsNone() {
    #expect(MobileChoice(rawValue: "") == nil)
    #expect(MobileChoice(rawValue: "both add") == nil)
    #expect(MobileChoice(rawValue: "page mac") == nil)
    #expect(MobileChoice(rawValue: "list add again") == nil)
  }
}
