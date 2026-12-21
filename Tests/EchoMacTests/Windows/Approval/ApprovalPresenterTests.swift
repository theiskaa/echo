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

  @Test("the prompt lets Unlock on, off until chosen, only for a device remembered that may control this Mac")
  func unlockOffered() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let offered = ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(52))
    #expect(offered.unlock.isEnabled)
    #expect(!offered.unlock.isOn)
    #expect(offered.choicesNote == nil)
    let watching = PromptChoice(control: false, remember: true, unlock: true)
    let watchingState = ApprovalPresenter.prompt(request, choice: watching, left: .seconds(52))
    #expect(!watchingState.unlock.isEnabled)
    #expect(!watchingState.unlock.isOn)
    #expect(watchingState.choicesNote == ApprovalWords.unlockNeedsControl)
    #expect(!watching.unlocks)
    let once = PromptChoice(control: true, remember: false, unlock: true)
    #expect(!ApprovalPresenter.prompt(request, choice: once, left: .seconds(52)).unlock.isEnabled)
    #expect(!once.unlocks)
  }

  @Test("the prompt lets Sound on, off until chosen, only for a device remembered, and says what turns it on")
  func hearOffered() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .iPhone)
    #expect(!ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(52)).hear.isOn)
    let offered = ApprovalPresenter.prompt(request, choice: PromptChoice(hear: true), left: .seconds(52))
    #expect(offered.hear.isEnabled)
    #expect(offered.hear.isOn)
    let once = PromptChoice(remember: false, hear: true)
    let onceState = ApprovalPresenter.prompt(request, choice: once, left: .seconds(52))
    #expect(!onceState.hear.isEnabled)
    #expect(!onceState.hear.isOn)
    #expect(onceState.choicesNote == ApprovalWords.needsRemember("work", device: .iPhone))
    #expect(!once.hears)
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
    #expect(!state.control.isOn)
    #expect(state.remember.isOn)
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
      .title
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

  @Test("macOS's confirmation names the Mac asking, cut like the prompt's, and Sound and Unlock only where they apply")
  func confirmation() {
    let long = PairingRequest(name: String(repeating: "x", count: 255), code: SampleCode.code, device: .mac)
    #expect(ApprovalPresenter.confirmation(long) == ApprovalWords.confirm(String(repeating: "x", count: 40) + "…"))
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let both = PromptChoice(hear: true, unlock: true)
    #expect(ApprovalPresenter.confirmation(request, choice: both) == ApprovalWords.confirmWithAll("work"))
    let hearing = PromptChoice(hear: true)
    #expect(ApprovalPresenter.confirmation(request, choice: hearing) == ApprovalWords.confirmWithHearing("work"))
    let once = PromptChoice(remember: false, hear: true, unlock: true)
    #expect(ApprovalPresenter.confirmation(request, choice: once) == ApprovalWords.confirm("work"))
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
