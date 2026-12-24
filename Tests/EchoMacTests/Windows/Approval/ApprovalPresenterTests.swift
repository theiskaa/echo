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
    #expect(offered.unlock?.isEnabled == true)
    #expect(offered.unlock?.isOn == false)
    #expect(offered.note == ApprovalWords.changeSomeLater)
    let watching = PromptChoice(control: false, remember: true, unlock: true)
    let watchingState = ApprovalPresenter.prompt(request, choice: watching, left: .seconds(52))
    #expect(watchingState.unlock?.isEnabled == false)
    #expect(watchingState.unlock?.isOn == false)
    #expect(watchingState.note == ApprovalWords.unlockNeedsControl)
    #expect(!watching.unlocks)
    let once = PromptChoice(control: true, remember: false, unlock: true)
    #expect(ApprovalPresenter.prompt(request, choice: once, left: .seconds(52)).unlock?.isEnabled == false)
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
    #expect(onceState.note == ApprovalWords.needsRemember)
    #expect(!once.hears)
    let watchingOnce = PromptChoice(control: false, remember: false)
    let watchingState = ApprovalPresenter.prompt(request, choice: watchingOnce, left: .seconds(52))
    #expect(watchingState.note == ApprovalWords.needsRememberToHear)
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
    #expect(state.symbol == MacIcon.shown(.mac, named: "work").symbol)
    #expect(state.message == ApprovalWords.message)
    #expect(state.control?.isOn == false)
    #expect(state.remember?.isOn == true)
    #expect(state.deny == ApprovalWords.deny)
    #expect(state.allow == ApprovalWords.allow)
    #expect(state.countdown == ApprovalWords.countdown("0:52"))
    let late = ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(-3), locale: english)
    #expect(late.countdown == ApprovalWords.countdown("0:00"))
  }

  @Test("a switch says what it gives away only once it is on")
  func saysOnceOn() {
    let request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let off = ApprovalPresenter.prompt(request, choice: PromptChoice(), left: .seconds(52))
    #expect(off.hear.detail == nil)
    #expect(off.unlock?.detail == nil)
    let on = ApprovalPresenter.prompt(request, choice: PromptChoice(hear: true, unlock: true), left: .seconds(52))
    #expect(on.hear.detail == ApprovalWords.hearDetail)
    #expect(on.unlock?.detail == ApprovalWords.unlockDetail)
    let once = PromptChoice(remember: false, hear: true, unlock: true)
    #expect(ApprovalPresenter.prompt(request, choice: once, left: .seconds(52)).hear.detail == nil)
  }

  @Test("a device that scanned is asked about as the prompt asks, but with no code, control or Remember")
  func scanned() {
    let scan = PairingRequest(scanned: "Maya’s iPhone", device: .iPhone)
    let state = ApprovalPresenter.scanned(scan, choice: PromptChoice(), left: .seconds(52), locale: english)
    #expect(state.symbol == MacIcon.iPhone.symbol)
    #expect(state.title == ApprovalWords.title("Maya’s iPhone"))
    #expect(state.countdown == ApprovalWords.countdown("0:52"))
    #expect(state.code == nil)
    #expect(state.control == nil)
    #expect(state.remember == nil)
    #expect(state.hear.isEnabled)
    #expect(state.unlock?.isEnabled == true)
    #expect(state.note == ApprovalWords.changeLater)
    #expect(state.deny == ApprovalWords.deny)
    #expect(state.allow == ApprovalWords.allow)
    let watches = ApprovalPresenter.scanned(scan, choice: PromptChoice(control: false), left: .seconds(52))
    #expect(watches.hear.isEnabled)
    #expect(watches.unlock == nil)
    #expect(watches.note == ApprovalWords.changeThisLater)
  }

  @Test("the sheet says which device to look at by what the device said it is, not by its name")
  func scannedKind() {
    func message(_ name: String, _ device: ViewerKind) -> String {
      ApprovalPresenter.scanned(PairingRequest(scanned: name, device: device), choice: PromptChoice(), left: .zero)
        .message
    }
    #expect(
      message("Studio", .iPad) == "It scanned the code on this Mac. Allow it only if the iPad says Click Allow."
    )
    #expect(
      message("Maya’s iPad", .iPhone)
        == "It scanned the code on this Mac. Allow it only if the iPhone says Click Allow."
    )
  }

  @Test("the prompt groups its code and asks to check the same code shows there")
  func groupedCode() {
    let state = ApprovalPresenter.prompt(
      PairingRequest(name: "work", code: SampleCode.code, device: .mac),
      choice: PromptChoice(),
      left: .seconds(52)
    )
    #expect(state.code == ApprovalState.Code(label: ApprovalWords.codeLabel("work"), digits: "599 397"))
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
    #expect(state.symbol == MacIcon.shown(.mac, named: "work").symbol)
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

  @Test("a name the asking device chose is cut to what the question can show")
  func longName() {
    let long = String(repeating: "x", count: 255)
    let state = ApprovalPresenter.prompt(
      PairingRequest(name: long, code: SampleCode.code, device: .mac),
      choice: PromptChoice(),
      left: .seconds(60)
    )
    let cut = ApprovalWords.title(String(repeating: "x", count: 40) + "…")
    #expect(state.title == cut)
    let scan = PairingRequest(scanned: long, device: .iPhone)
    #expect(ApprovalPresenter.scanned(scan, choice: PromptChoice(), left: .seconds(60)).title == cut)
    #expect(ApprovalPresenter.shown("work") == "work")
  }
}
