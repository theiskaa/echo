import EchoTestSupport
import Testing

@testable import EchoMobile

@MainActor
struct StageInputFocusTests {
  // Input controlling Studio, telling what it wants of the Mac's focus.
  private func controlling() -> (StageInput, Recorder<Bool>) {
    let (input, _) = StageInput.kept()
    let wanted = Recorder<Bool>()
    input.events.focusWanted = { wanted.record($0) }
    input.show(.controlling)
    return (input, wanted)
  }

  @Test("at Fit the stage wants focus only while controlling and taking the keys, with no hardware keyboard attached")
  func wanted() {
    let (input, wanted) = controlling()
    input.hardwareKeyboard = true
    input.hardwareKeyboard = false
    input.draw(.studio(.watching))
    #expect(wanted.all == [true, false, true, false])
  }

  @Test("a pause control comes back from leaves the focus wanted, so a move meanwhile is told apart, until it won't")
  func wantedThroughAPause() {
    let (input, wanted) = controlling()
    input.draw(.studio(.controlling) { .reconnecting($0) })
    #expect(wanted.all == [true])
    input.draw(.studio(.watching) { .reconnecting($0) })
    #expect(wanted.all == [true, false])
  }

  @Test("with a hardware keyboard the stage wants focus only while zoomed past Fit, controlling and taking the keys")
  func wantedForTheCaret() {
    let (input, wanted) = controlling()
    input.hardwareKeyboard = true
    input.zoomed = true
    input.zoomed = false
    input.zoomed = true
    input.draw(.studio(.watching))
    #expect(wanted.all == [true, false, true, false, true, false])
  }

  @Test("a hardware keyboard attached takes the on-screen keyboard away, even one the person brought")
  func hardwareKeyboard() {
    let (input, _) = controlling()
    input.toggleKeyboard()
    input.hardwareKeyboard = true
    #expect(!input.typing)
  }

  @Test("a key from a hardware keyboard GameController never reported tells one is attached, so focus isn't wanted")
  func keyTellsHardwareKeyboard() {
    let (input, wanted) = controlling()
    input.toggleKeyboard()
    _ = input.began(.test(0x04, 0, "a"))
    #expect(input.hardwareKeyboard)
    #expect(!input.typing)
    #expect(wanted.all == [true, false])
  }
}
