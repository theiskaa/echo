import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct TypingStripPresenterTests {
  private func shown(_ waiting: String, composing: String = "", note: HeldText.Note? = nil) -> TypingShown {
    var shown = TypingShown()
    shown.waiting = waiting
    shown.composing = composing
    shown.note = note
    return shown
  }

  @Test("the strip shows only while text is held, and not while More's tray stands in its place")
  func shows() {
    #expect(TypingStripPresenter.state(TypingShown(), mac: "Studio", trayOpen: false) == nil)
    #expect(TypingStripPresenter.state(shown("hi"), mac: "Studio", trayOpen: true) == nil)
    let strip = TypingStripPresenter.state(shown("hi", composing: "かな"), mac: "Studio", trayOpen: false)
    #expect(strip?.waiting == "hi")
    #expect(strip?.composing == "かな")
    #expect(strip?.canSend == true)
    #expect(strip?.note == nil)
  }

  @Test("while paused what is typed waits and Send waits; after, the strip says it may not have reached the Mac")
  func notes() {
    let paused = TypingStripPresenter.state(shown("hi", note: .paused), mac: "Studio", trayOpen: false)
    #expect(paused?.note == "The picture is paused. What you type waits here.")
    #expect(paused?.canSend == false)
    let back = TypingStripPresenter.state(shown("hi", note: .mayNotHaveReached), mac: "Studio", trayOpen: false)
    #expect(back?.note == "This may not have reached Studio.")
    #expect(back?.canSend == true)
  }

  @Test("an input method's composition alone shows the strip, with nothing to send")
  func composingAlone() {
    let strip = TypingStripPresenter.state(shown("", composing: "한"), mac: "Studio", trayOpen: false)
    #expect(strip?.canSend == false)
  }
}
