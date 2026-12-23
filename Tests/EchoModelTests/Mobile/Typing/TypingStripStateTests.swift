import EchoModel
import Testing

struct TypingStripStateTests {
  @Test("VoiceOver hears the note, or with none what was typed over a pause, or else the lines kept apart")
  func announced() {
    var strip = TypingStripState(
      waiting: "",
      composing: "",
      note: "The picture is paused.",
      send: "",
      sendAndReturn: "",
      canSend: false,
      attempts: [TypingStripAttempt(id: 0, text: "ls", heading: "May not have reached Studio")],
      ahead: TypingStripAttempt(id: 1, text: "pwd", heading: "Not sent yet")
    )
    #expect(strip.announced == "The picture is paused.")
    strip.note = nil
    #expect(strip.announced == "Not sent yet")
    strip.ahead = nil
    #expect(strip.announced == "May not have reached Studio")
  }
}
