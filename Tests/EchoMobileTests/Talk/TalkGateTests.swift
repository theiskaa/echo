import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct TalkGateTests {
  @Test("a talk starts while the person controls, the keyboard up or not, and never while they watch")
  func open() {
    let input = StageInput.controlling().0
    #expect(TalkGate.of(input) == .open)
    input.typing = true
    #expect(TalkGate.of(input) == .open)
    input.show(.watching)
    #expect(TalkGate.of(input) == .shut)
  }

  @Test("the trackpad's lesson keeps a talk from starting only where it stands, not once fingers point by touch")
  func lesson() {
    let input = StageInput.controlling().0
    input.touchMode = .trackpad
    input.startLesson()
    #expect(TalkGate.of(input) == .practising)
    input.touchMode = .touch
    #expect(input.lessonStep != nil)
    #expect(TalkGate.of(input) == .open)
  }

  @Test("a password field, text that waits and iOS's dictation keep a talk from starting, and an empty line doesn't")
  func refusals() {
    let password = StageInput.controlling().0
    password.secret = true
    #expect(TalkGate.of(password) == .password)
    let waiting = StageInput.controlling().0
    waiting.draft("half a line")
    #expect(TalkGate.of(waiting) == .unfinished)
    let line = StageInput.controlling().0
    line.typing = true
    line.line = true
    #expect(TalkGate.of(line) == .open)
    line.draft("half a line")
    #expect(TalkGate.of(line) == .unfinished)
    let dictating = StageInput.controlling().0
    dictating.dictating(true)
    #expect(TalkGate.of(dictating) == .dictating)
  }
}
