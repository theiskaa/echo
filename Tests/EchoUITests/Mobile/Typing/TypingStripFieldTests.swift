import SwiftUI
import Testing

@testable import EchoUI

struct TypingStripFieldTests {
  private func state(
    waiting: String = "",
    composing: String = "",
    after: String = "",
    placeholder: String = "",
    caret: Int? = nil
  ) -> TypingStripState {
    TypingStripState(
      waiting: waiting,
      composing: composing,
      after: after,
      note: nil,
      send: "Insert",
      sendAndReturn: "Insert and Return",
      canSend: true,
      placeholder: placeholder,
      caret: caret
    )
  }

  @Test("the field writes what waits, then the composition underlined, then what reads after it")
  func composed() {
    let composed = state(waiting: "Hello ", composing: "wor", after: "ld").composed
    #expect(String(composed.characters) == "Hello world")
    let underlined = composed.runs
      .map { (String(composed[$0.range].characters), $0.underlineStyle) }
    #expect(underlined.map(\.0) == ["Hello ", "wor", "ld"])
    #expect(underlined.map { $0.1 == nil } == [true, false, true])
    #expect(underlined[1].1 == .single)
  }

  @Test("with nothing composing the field's words carry no underline")
  func composedPlain() {
    let composed = state(waiting: "Hello").composed
    #expect(String(composed.characters) == "Hello")
    #expect(composed.runs.allSatisfy { $0.underlineStyle == nil })
  }

  @Test("VoiceOver reads what waits with the word being chosen, or the placeholder while nothing does")
  func spoken() {
    #expect(state(waiting: "Hello ", composing: "wor", after: "ld", placeholder: "Line").spoken == "Hello world")
    #expect(state(composing: "wor", placeholder: "Line").spoken == "wor")
    #expect(state(placeholder: "Line for Studio").spoken == "Line for Studio")
    #expect(state().spoken.isEmpty)
  }

  @Test("the caret marks the character before it, the first at the start, the last past the end, none without one")
  func caretMark() {
    #expect(mark(0, in: 5) == "before 0")
    #expect(mark(1, in: 5) == "after 0")
    #expect(mark(3, in: 5) == "after 2")
    #expect(mark(5, in: 5) == "after 4")
    #expect(mark(9, in: 5) == "after 4")
    #expect(mark(2, in: 0) == nil)
    #expect(mark(nil, in: 5) == nil)
  }

  // Where the caret at `caret` stands against `count` characters, as words: before or after, and which.
  private func mark(_ caret: Int?, in count: Int) -> String? {
    state(caret: caret)
      .caretMark(in: count)
      .map { "\($0.after ? "after" : "before") \($0.index)" }
  }
}
