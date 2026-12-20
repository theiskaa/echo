import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct ApprovalPresenterTests {
  private let english = Locale(identifier: "en_US")

  @Test("the prompt offers Unlock, off until chosen, only to a device remembered that may control this Mac")
  func unlockOffered() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let offered = ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(52))
    #expect(offered.unlock == ApprovalWords.unlock)
    #expect(!offered.unlocks)
    let watching = PromptChoice(control: false, remember: true, unlock: true)
    #expect(ApprovalPresenter.prompt(request, choice: watching, left: .seconds(52)).unlock == nil)
    #expect(!watching.unlocks)
    let once = PromptChoice(control: true, remember: false, unlock: true)
    #expect(ApprovalPresenter.prompt(request, choice: once, left: .seconds(52)).unlock == nil)
    #expect(!once.unlocks)
  }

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

  @Test("a request that ran out says nobody answered in time and that the Mac wasn't let in, with nothing to press")
  func ranOut() {
    let state = ApprovalPresenter.ranOut(PairingRequest(name: "work", code: SampleCode.code, device: .mac))
    #expect(state.ranOut)
    #expect(state.title == ApprovalWords.noAnswerInTime)
    #expect(state.message == ApprovalWords.wasntLetIn("work"))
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
