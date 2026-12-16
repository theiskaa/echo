import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoApp

@MainActor
struct ApprovalPresenterTests {
  private let english = Locale(identifier: "en_US")

  @Test("the prompt shows who asks, the code, the choices and the time left as minutes and seconds")
  func prompt() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let state = ApprovalPresenter.prompt(
      request,
      choice: PromptChoice(control: false, remember: true),
      left: .seconds(52),
      locale: english
    )
    #expect(state.title == ApprovalWords.title("work"))
    #expect(!state.controls)
    #expect(state.remembers)
    #expect(state.countdown == ApprovalWords.countdown("0:52"))
    let late = ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(-3), locale: english)
    #expect(late.countdown == ApprovalWords.countdown("0:00"))
  }

  @Test("the prompt's Remember says this iPad or this iPhone by what the device said it is, and a Mac's own name")
  func rememberKind() {
    func remember(_ name: String, _ device: ViewerKind) -> String {
      ApprovalPresenter.prompt(
        PairingRequest(name: name, code: SampleCode.code, device: device),
        choice: PromptChoice(),
        left: .seconds(52)
      )
      .remember
    }
    #expect(remember("Studio", .iPad) == "Remember this iPad")
    #expect(remember("Maya’s iPad", .iPhone) == "Remember this iPhone")
    #expect(remember("Maya’s iPad", .mac) == "Remember Maya’s iPad")
  }

  @Test("the prompt groups its code and asks to check the same code shows there")
  func groupedCode() {
    let state = ApprovalPresenter.prompt(
      PairingRequest(name: "work", code: SampleCode.code, device: .mac),
      choice: PromptChoice(),
      left: .seconds(52)
    )
    #expect(state.code == "599 397")
    #expect(state.codeLabel == ApprovalWords.codeLabel("work"))
  }

  @Test("the countdown turns orange in its last ten seconds, as it reads 0:10")
  func urgent() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    func prompt(_ left: Duration) -> ApprovalState {
      ApprovalPresenter.prompt(request, choice: PromptChoice(), left: left, locale: english)
    }
    #expect(!prompt(.seconds(11)).urgent)
    #expect(!prompt(.milliseconds(10_600)).urgent)
    let reads10 = prompt(.milliseconds(10_400))
    #expect(reads10.urgent)
    #expect(reads10.countdown == ApprovalWords.countdown("0:10"))
    #expect(prompt(.seconds(1)).urgent)
  }

  @Test("a request that went in its last second unanswered ran out; one answered here or cancelled earlier didn't")
  func ranOut() {
    #expect(ApprovalPresenter.ranOut(upFor: .seconds(59), answered: false))
    #expect(ApprovalPresenter.ranOut(upFor: .seconds(61), answered: false))
    #expect(!ApprovalPresenter.ranOut(upFor: .seconds(60), answered: true))
    #expect(!ApprovalPresenter.ranOut(upFor: .milliseconds(58_900), answered: false))
    let state = ApprovalPresenter.ranOut(PairingRequest(name: "work", code: SampleCode.code, device: .mac))
    #expect(state.ranOut)
    #expect(state.title == ApprovalWords.noAnswerInTime)
    #expect(state.message == ApprovalWords.wasntLetIn("work"))
  }

  @Test("a request with no code shows no card: a device that scanned is answered where the code showed")
  func scannedShowsNoCard() {
    let compared = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    #expect(ApprovalPresenter.card(compared) == compared)
    #expect(ApprovalPresenter.card(PairingRequest(scanned: "iPhone", device: .mac)) == nil)
    #expect(ApprovalPresenter.card(nil) == nil)
  }

  @Test("Allow doesn't count in a request's first 700 ms, nor for another request's code")
  func allowCounts() {
    #expect(!ApprovalPresenter.counts(id: "599397", shown: "599397", upFor: .milliseconds(699)))
    #expect(ApprovalPresenter.counts(id: "599397", shown: "599397", upFor: .milliseconds(700)))
    #expect(!ApprovalPresenter.counts(id: "599397", shown: "123456", upFor: .seconds(5)))
    #expect(!ApprovalPresenter.counts(id: "599397", shown: nil, upFor: .seconds(5)))
  }

  @Test("Allow lets a Mac in at once only when the person pressed it and made every choice themselves")
  func confirms() {
    #expect(!ApprovalPresenter.confirms(.person, choicesByPerson: true))
    #expect(ApprovalPresenter.confirms(.elsewhere, choicesByPerson: true))
    #expect(ApprovalPresenter.confirms(.person, choicesByPerson: false))
  }

  @Test("a confirmed Allow counts only while the same request asks, with the choices it was confirmed for")
  func confirmedCounts() {
    let asked = PromptChoice(control: false, remember: false)
    #expect(ApprovalPresenter.counts(id: "599397", asking: "599397", choice: asked, confirmedFor: asked))
    #expect(!ApprovalPresenter.counts(id: "599397", asking: nil, choice: asked, confirmedFor: asked))
    #expect(!ApprovalPresenter.counts(id: "599397", asking: "123456", choice: asked, confirmedFor: asked))
    let changed = PromptChoice(control: false, remember: true)
    #expect(!ApprovalPresenter.counts(id: "599397", asking: "599397", choice: changed, confirmedFor: asked))
  }

  @Test("macOS's confirmation names the Mac asking, cut like the prompt's")
  func confirmation() {
    let long = PairingRequest(name: String(repeating: "x", count: 255), code: SampleCode.code, device: .mac)
    #expect(ApprovalPresenter.confirmation(long) == ApprovalWords.confirm(String(repeating: "x", count: 40) + "…"))
  }

  @Test("a name the asking Mac chose is cut to what the prompt can show")
  func longName() {
    let long = String(repeating: "x", count: 255)
    let state = ApprovalPresenter.prompt(
      PairingRequest(name: long, code: SampleCode.code, device: .mac),
      choice: PromptChoice(),
      left: .seconds(60)
    )
    #expect(state.title == ApprovalWords.title(String(repeating: "x", count: 40) + "…"))
    #expect(ApprovalPresenter.shown("work") == "work")
  }
}
