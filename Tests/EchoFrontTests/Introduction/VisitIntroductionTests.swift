import EchoModel
import EchoTestSupport
import Testing

@testable import EchoFront

struct VisitIntroductionTests {
  private static func visit(
    _ chrome: ViewerChromeState,
    letIn: Bool,
    pairing: Bool = false,
    onStage: Bool = false
  ) -> VisitShown {
    VisitShown(
      address: "work",
      choiceID: "work",
      serial: 1,
      chrome: chrome,
      letIn: letIn,
      ended: false,
      pairing: pairing,
      onStage: onStage,
      pulse: 0
    )
  }

  @Test("a visit ends the introduction with its picture")
  func picture() {
    let chrome = ChromeFacts.chrome(.connected(.sample()))
    #expect(Self.visit(chrome, letIn: true, onStage: true).endsIntroduction)
  }

  @Test("a Mac that let this device in but has no picture yet, as a locked one, ends it with its message")
  func message() {
    var chrome = ChromeFacts.chrome(.connecting)
    chrome.message = ViewerMessage(title: "work is locked", body: "Unlock it there.")
    #expect(Self.visit(chrome, letIn: true).endsIntroduction)
  }

  @Test("it never ends while connecting, comparing a code or waiting for Allow, nor let in but still connecting")
  func notYet() {
    #expect(!Self.visit(ChromeFacts.chrome(.connecting), letIn: false).endsIntroduction)
    let comparing = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false))
    #expect(!Self.visit(comparing, letIn: false, pairing: true).endsIntroduction)
    let waiting = ChromeFacts.chrome(.waiting(SampleCode.code, matched: true))
    #expect(!Self.visit(waiting, letIn: false, pairing: true).endsIntroduction)
    #expect(!Self.visit(ChromeFacts.chrome(.connecting), letIn: true).endsIntroduction)
  }
}
