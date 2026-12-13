import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct CodeQuestionTests {
  @Test("a yes said for the code shown before its question is asked answers that question as it comes")
  func yesBeforeTheQuestion() async {
    let question = CodeQuestion()
    question.agree(to: SampleCode.code)
    #expect(await question.ask(SampleCode.code))
  }

  @Test("a yes said before the question answers only a question about that code, and only once")
  func earlyYesIsTheCodesOwn() async {
    let question = CodeQuestion()
    let other = PairingCode(
      host: KeyHash.sample("other host"),
      viewer: KeyHash.sample("other viewer"),
      hostValue: PairingBytes(InlineArray(repeating: 1)),
      viewerValue: PairingBytes(InlineArray(repeating: 2))
    )
    question.agree(to: other)
    async let asked = question.ask(SampleCode.code)
    await settle()
    question.answer(false)
    #expect(await asked == false)
    async let again = question.ask(other)
    await settle()
    question.answer(false)
    #expect(await again == false)
  }

  @Test("a yes said after the question is asked answers it")
  func yesAfterTheQuestion() async {
    let question = CodeQuestion()
    async let asked = question.ask(SampleCode.code)
    await settle()
    question.agree(to: SampleCode.code)
    #expect(await asked)
  }
}
