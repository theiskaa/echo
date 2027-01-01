import EchoModel
import EchoTestSupport
import Testing

@testable import EchoFront

struct IntroductionPresenterTests {
  private static func pairing(
    _ phase: VisitPhase,
    pairing: Bool = true
  ) throws -> (frame: IntroductionFrameState, message: ViewerMessage) {
    let visit = VisitShown(
      address: "work",
      choiceID: "work",
      serial: 1,
      chrome: ChromeFacts.chrome(phase),
      letIn: false,
      ended: false,
      pairing: pairing,
      onStage: false,
      pulse: 0
    )
    return try #require(IntroductionPresenter.pairing(visit, on: .add))
  }

  @Test("the welcome has Get Started on Return, Not Now, which leaves for Echo itself, and neither Back nor Esc")
  func welcome() {
    let frame = IntroductionPresenter.welcome(line: "See your Mac here.")
    #expect(frame.main?.title == IntroductionWords.getStarted)
    #expect(frame.main?.takesReturn == true)
    #expect(frame.quiet == IntroductionButton(title: "Not Now", event: .introduction(.skip)))
    #expect(frame.back == nil)
    #expect(frame.escape == nil)
  }

  @Test("a page after it has Back, which Esc presses")
  func page() {
    let frame = IntroductionPresenter.page(.use, title: "How will you use this Mac?", line: "")
    #expect(frame.back?.event == .introduction(.back))
    #expect(frame.escape == .introduction(.back))
  }

  @Test("every page says how far along it is, so the next one comes in from ahead and the last one from behind")
  func place() throws {
    for steps in [IntroductionProgress.mac, IntroductionProgress.mobile] {
      let places = steps.dropFirst()
        .map { IntroductionPresenter.page($0, title: "", line: "").place }
      #expect([IntroductionPresenter.welcome(line: "").place] + places == Array(steps.indices))
    }
    let (code, _) = try Self.pairing(.waiting(SampleCode.code, matched: false))
    #expect(code.place == IntroductionPresenter.page(.add, title: "", line: "").place)
  }

  @Test("a page's button answers Return only once what the page asks for is there")
  func onward() {
    #expect(!IntroductionPresenter.onward(IntroductionWords.notNow, ready: false).takesReturn)
    #expect(!IntroductionPresenter.onward(IntroductionWords.notNow, ready: false).isProminent)
    #expect(IntroductionPresenter.onward(IntroductionWords.done, ready: true).takesReturn)
  }

  @Test("They Match is the accent button but Return never presses it, and the code has Back to leave by")
  func code() throws {
    let (frame, message) = try Self.pairing(.waiting(SampleCode.code, matched: false))
    #expect(message.code != nil)
    #expect(frame.main?.event == .viewer(.codesMatch))
    #expect(frame.main?.isProminent == true)
    #expect(frame.main?.takesReturn == false)
    #expect(frame.quiet?.event == .viewer(.codesDiffer))
    #expect(frame.back?.event == .viewer(.leave))
  }

  @Test("Esc leaves from the code, as from any message with no Esc of its own")
  func escape() throws {
    let (frame, message) = try Self.pairing(.waiting(SampleCode.code, matched: false))
    #expect(frame.escape == .viewer(message.escape ?? .leave))
    #expect(frame.escape != nil)
  }

  @Test("connecting and waiting for Allow have the visit's Cancel, and no Back")
  func waits() throws {
    for phase in [VisitPhase.connecting, .waiting(SampleCode.code, matched: true), .waiting(nil, matched: true)] {
      let (frame, _) = try Self.pairing(phase)
      #expect(frame.main == nil)
      #expect(frame.quiet?.event == .viewer(.leave))
      #expect(frame.quiet?.title == ViewerWords.cancel)
      #expect(frame.back == nil)
    }
  }

  @Test("the mark sends out rings only while connecting")
  func rings() throws {
    #expect(try Self.pairing(.connecting).frame.isBusy)
    #expect(try !Self.pairing(.waiting(SampleCode.code, matched: false)).frame.isBusy)
    #expect(try !Self.pairing(.waiting(SampleCode.code, matched: true)).frame.isBusy)
  }

  @Test("the page keeps the step it began on, and its words are the message's")
  func words() throws {
    let (frame, message) = try Self.pairing(.waiting(SampleCode.code, matched: false))
    #expect(frame.step == .add)
    #expect(frame.title == message.title)
    #expect(frame.line == message.body)
  }

  @Test("a visit with its picture, or none of its own page yet, is no page of the introduction")
  func picture() {
    #expect(IntroductionPresenter.pairing(.connected(at: "work"), on: .find) == nil)
  }
}
