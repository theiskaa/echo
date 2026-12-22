import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputTypingTests {
  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  // Studio's picture paused while it was controlled, as a link going quiet leaves it.
  private var paused: ViewerChromeState {
    var chrome = ViewerChromeState.studio(.controlling)
    chrome.mode = .watching
    chrome.canControl = false
    chrome.controlReturns = true
    chrome.dimmed = true
    return chrome
  }

  @Test("text typed on the on-screen keyboard goes as text, its own Return and Tab keys as Return and Tab")
  func typesText() throws {
    let (input, sent) = StageInput.controlling()
    input.type("hi")
    input.type("\n")
    input.type("\t")
    #expect(
      try sent.all == [
        text("hi"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false), .key(KeyCode.tab, true),
        .key(KeyCode.tab, false),
      ]
    )
  }

  @Test("text of several characters with a line break inside waits in the strip, pressing no key")
  func lineBreakInsideWaits() {
    let (input, sent) = StageInput.controlling()
    input.type("rm -rf build\nls")
    #expect(sent.all.isEmpty)
    #expect(input.typed.waiting == "rm -rf build\nls")
    #expect(input.typed.problem == .lineBreak)
    #expect(!input.typed.sends)
  }

  @Test("a modifier on for the next key goes with the next character typed, then up with nothing held")
  func onceGoesWithText() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.type("c")
    #expect(try sent.all == [.key(KeyCode.leftCommand, true, .command), text("c"), .key(KeyCode.leftCommand, false)])
    #expect(input.row.latches[.command] == .off)
  }

  @Test("Return from the keyboard goes with the latched modifiers, and each comes up with only what stays held")
  func returnWithLatches() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.option)
    let before = sent.all.count
    input.type("\n")
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.returnKey, true, .option), .key(KeyCode.returnKey, false, .option),
        .key(KeyCode.leftOption, false),
      ]
    )
  }

  @Test("a locked modifier stays down through what is typed, and the Mac lets everything go as control ends")
  func lockedStaysThenLetGo() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.shift)
    input.tapRow(.shift, at: .milliseconds(200))
    #expect(input.row.latches[.shift] == .locked)
    input.type("a")
    #expect(try sent.all.last == text("a"))
    #expect(input.row.latches[.shift] == .locked)
    input.draw(.studio(.watching))
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(input.row.latches[.shift] == .off)
  }

  @Test("a character typed after Switch Apps goes after ⌘'s up, so q types q rather than quitting the app picked")
  func textAfterSwitchApps() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.switchApps)
    input.type("q")
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.leftCommand, false), text("q")])
    #expect(!input.keys.isSwitching)
  }

  @Test("q typed with ⌃⌘ on isn't sent, says it would lock the Mac, and the modifiers stay on")
  func refusesLock() throws {
    let (input, sent) = StageInput.controlling()
    let cut = Recorder<CutOff>()
    input.events.cutOff = { what, _ in cut.record(what) }
    input.tapRow(.control)
    input.tapRow(.command)
    let before = sent.all.count
    input.type("q")
    #expect(sent.all.count == before)
    #expect(cut.all == [.locks])
    #expect(input.row.latches[.command] == .once)
  }

  @Test("a capital Q typed with only command on isn't sent, as with shift it would log out of the Mac")
  func refusesCapitalQ() {
    let (input, sent) = StageInput.controlling()
    let cut = Recorder<CutOff>()
    input.events.cutOff = { what, _ in cut.record(what) }
    input.tapRow(.command)
    let before = sent.all.count
    input.type("Q")
    #expect(sent.all.count == before)
    #expect(cut.all == [.logsOut])
  }

  @Test("a character refused, or taken as a shortcut, leaves nothing for a fix to delete on the Mac")
  func shortcutForgetsTail() throws {
    let delete = try InputMessage.key(KeyCode.delete, true)
    let (refusing, refused) = StageInput.controlling()
    refusing.tapRow(.control)
    refusing.tapRow(.command)
    refusing.type("q")
    let before = refused.all.count
    refusing.typeReplacing(0..<1, with: "w")
    #expect(
      !refused.all.dropFirst(before)
        .contains(delete)
    )
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.tapRow(.command, at: .milliseconds(200))
    input.type("z")
    let after = sent.all.count
    input.typeReplacing(0..<1, with: "Z")
    #expect(
      !sent.all.dropFirst(after)
        .contains(delete)
    )
  }

  @Test("q typed while ⌥⇧Tab holds ⇧⌘ on the Mac in ⌥⇧'s place isn't sent, as it would log out of the Mac")
  func refusesThroughSwitcherRemap() {
    let (input, sent) = StageInput.controlling()
    let cut = Recorder<CutOff>()
    input.events.cutOff = { what, _ in cut.record(what) }
    let shift = 1 << 17
    let option = 1 << 19
    _ = input.began(.test(0xE1, shift))
    _ = input.began(.test(0xE2, shift | option))
    _ = input.began(.test(0x2B, shift | option, "\t"))
    _ = input.ended(.test(0x2B, shift | option, "\t"))
    let before = sent.all.count
    input.type("q")
    #expect(sent.all.count == before)
    #expect(cut.all == [.logsOut])
  }

  @Test("Send types what waits with nothing held, so a q waiting goes as a q even with ⌃⌘ on")
  func sendGoesPlainly() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("q")
    input.tapRow(.control)
    input.tapRow(.command)
    let before = sent.all.count
    input.sendTyped(returning: false)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftControl, false, .command), .key(KeyCode.leftCommand, false), text("q"),
        .key(KeyCode.leftControl, true, .control), .key(KeyCode.leftCommand, true, [.control, .command]),
      ]
    )
  }

  @Test("longer text never becomes shortcuts: ⌘ locked comes up around it, so the q in \"okq\" types q")
  func longerTextWithLockedCommand() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.tapRow(.command, at: .milliseconds(200))
    let before = sent.all.count
    input.type("okq")
    #expect(try Array(sent.all.dropFirst(before)) == plainOkQ())
    #expect(input.row.latches[.command] == .locked)
  }

  @Test("longer text never becomes shortcuts: ⌘ held on a hardware keyboard comes up around it on the Mac")
  func longerTextWithHeldCommand() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(0xE3, 1 << 20))
    let before = sent.all.count
    input.type("okq")
    #expect(try Array(sent.all.dropFirst(before)) == plainOkQ())
  }

  @Test("a fix's Deletes go with nothing held on the Mac, so with ⌥⇧⌘ locked none empties the Trash")
  func fixDeletesWithNothingHeld() throws {
    let (input, sent) = StageInput.controlling()
    for modifier in [KeyRowKey.option, .shift, .command] {
      input.tapRow(modifier)
      input.tapRow(modifier, at: .milliseconds(200))
    }
    input.type("teh")
    let before = sent.all.count
    input.typeReplacing(1..<3, with: "he")
    let delete: [InputMessage] = try [.key(KeyCode.delete, true), .key(KeyCode.delete, false)]
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftOption, false, [.shift, .command]), .key(KeyCode.leftShift, false, .command),
        .key(KeyCode.leftCommand, false),
      ] + delete + delete + [
        text("he"), .key(KeyCode.leftOption, true, .option), .key(KeyCode.leftShift, true, [.option, .shift]),
        .key(KeyCode.leftCommand, true, [.option, .shift, .command]),
      ]
    )
    #expect(input.row.latches[.command] == .locked)
  }

  @Test("longer text lifts a hardware ⌘ held on the right by its own key, and puts it down again")
  func longerTextWithRightCommand() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(0xE7, 1 << 20))
    let before = sent.all.count
    input.type("ok")
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.rightCommand, false), text("ok"), .key(KeyCode.rightCommand, true, .command),
      ]
    )
  }

  // "ok", Return and "q" as typed with ⌘ held on the Mac: ⌘ comes up first and goes down again after.
  private func plainOkQ() throws -> [InputMessage] {
    try [
      .key(KeyCode.leftCommand, false), text("okq"), .key(KeyCode.leftCommand, true, .command),
    ]
  }

  @Test("Delete goes as one Delete, ended by a fix reaching what was sent, which deletes it there and types it again")
  func deletesAndFixes() throws {
    let (input, sent) = StageInput.controlling()
    input.type("teh")
    input.typeDelete()
    input.typeReplacing(0..<2, with: "th")
    let delete: [InputMessage] = try [.key(KeyCode.delete, true), .key(KeyCode.delete, false)]
    #expect(try sent.all == [text("teh")] + delete + delete + delete + [text("th")])
  }

  @Test("Delete with ⌘ locked, after text sent with it, leaves nothing of that text for a fix to delete on the Mac")
  func commandDeleteForgetsTail() {
    let (input, _) = StageInput.controlling()
    input.tapRow(.command)
    input.tapRow(.command, at: .milliseconds(200))
    input.type("hello")
    input.typeDelete()
    #expect(input.buffer.text.isEmpty)
  }

  @Test("while the picture is paused what is typed waits, Send waits, and the picture coming back sends nothing")
  func pausedWaits() throws {
    let (input, sent) = StageInput.controlling()
    input.toggleKeyboard()
    input.draw(paused)
    let typed = { sent.all.filter { $0 != .letGo(LetGo()) } }
    input.type("hi")
    input.sendTyped(returning: false)
    #expect(typed().isEmpty)
    #expect(input.typed.waiting == "hi")
    #expect(input.typed.note == .paused)
    #expect(input.typing)
    input.draw(.studio(.controlling))
    #expect(typed().isEmpty)
    input.sendTyped(returning: true)
    #expect(try typed() == [text("hi"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)])
    #expect(!input.typed.drafts)
  }

  // Dictates `words`, which wait in the strip.
  private func draft(_ input: StageInput, _ words: String) {
    input.dictating(true)
    input.type(words)
    input.dictating(false)
  }

  @Test("sends just before a pause are kept apart with their Return, the unsent draft untouched, and resume sends none")
  func sentBeforePauseKeptApart() {
    let (input, sent) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: true)
    draft(input, "B")
    input.sendTyped(returning: false)
    draft(input, "C")
    let before = sent.all.count
    input.draw(paused)
    input.draw(.studio(.controlling))
    let after = sent.all.dropFirst(before)
    #expect(after.allSatisfy { $0 == .letGo(LetGo()) })
    #expect(input.typed.waiting == "C")
    #expect(input.typed.attempts == [.init(text: "A", returned: true), .init(text: "B", returned: false)])
  }

  @Test("an uncertain send comes back to edit without its Return, and what was written waits, back once it is sent")
  func editAttempt() throws {
    let (input, sent) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: true)
    draft(input, "C")
    input.draw(paused)
    input.draw(.studio(.controlling))
    input.editAttempt(0)
    #expect(input.typed.waiting == "A")
    #expect(input.typed.attempts == [.init(text: "C", returned: false, waits: true)])
    #expect(input.typed.note == .moved)
    let before = sent.all.count
    input.sendTyped(returning: false)
    #expect(try Array(sent.all.dropFirst(before)) == [text("A")])
    #expect(input.typed.waiting == "C")
    #expect(input.typed.attempts.isEmpty)
    #expect(input.typed.note == .moved)
  }

  @Test("a line brought back that makes way for another keeps its place among the uncertain, with its Return")
  func uncertainStaysUncertain() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: true)
    draft(input, "C")
    input.draw(paused)
    input.editAttempt(0)
    input.editAttempt(0)
    #expect(input.typed.waiting == "C")
    #expect(input.typed.attempts == [.init(text: "A", returned: true)])
  }

  @Test("lines that wait come back the last first, and the second of two quick taps never reaches the one come back")
  func waitingLinesComeBack() {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    draft(input, "A")
    input.sendTyped(returning: false)
    draft(input, "B")
    input.sendTyped(returning: false)
    draft(input, "C")
    input.draw(paused)
    input.editAttempt(0)
    input.typeDelete()
    draft(input, "D")
    input.editAttempt(0)
    #expect(input.typed.waiting == "B")
    let before = sent.all.count
    input.clearTyped()
    input.clearTyped()
    #expect(input.typed.waiting == "D")
    clock.advance(by: HeldText.settling)
    input.clearTyped()
    #expect(input.typed.waiting == "C")
    clock.advance(by: HeldText.settling)
    input.clearTyped()
    #expect(!input.typed.drafts)
    #expect(input.typed.attempts.isEmpty)
    #expect(sent.all.count == before)
  }

  @Test("the second of two quick taps on Discard never turns Line off, and a later one does")
  func doubledDiscardKeepsLine() {
    let clock = ManualClock()
    let (input, _) = StageInput.controlling(clock: clock)
    #expect(input.choose(line: true))
    draft(input, "git push")
    input.clearTyped()
    #expect(!input.choose(line: false))
    #expect(input.line)
    clock.advance(by: HeldText.settling)
    #expect(input.choose(line: false))
    #expect(!input.line)
  }

  @Test("what is still being dictated never goes into a line that came back, and dictating anew does")
  func dictationLeavesLineAlone() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: false)
    input.draw(paused)
    input.dictating(true)
    input.type("hello")
    input.editAttempt(0)
    input.type(" world")
    #expect(input.typed.waiting == "A")
    input.dictating(false)
    draft(input, " B")
    #expect(input.typed.waiting == "A B")
  }

  @Test("no line comes back into a password field")
  func passwordFieldTakesNoLine() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: false)
    input.draw(paused)
    input.secret = true
    input.editAttempt(0)
    #expect(!input.typed.drafts)
    #expect(input.typed.attempts.count == 1)
  }

  @Test("a discarded uncertain send is gone, and the visit ending leaves none")
  func discardAttempt() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: false)
    draft(input, "B")
    input.sendTyped(returning: true)
    input.draw(paused)
    input.discardAttempt(0)
    #expect(input.typed.attempts == [.init(text: "B", returned: true)])
    input.end()
    #expect(input.typed.attempts.isEmpty)
    #expect(!input.typed.shows)
  }

  @Test("the on-screen keyboard comes only while controlling, and goes as control is given back or the visit ends")
  func keyboardFollowsControl() {
    let (input, _) = StageInput.kept()
    input.show(.watching)
    input.toggleKeyboard()
    #expect(!input.typing)
    input.show(.controlling)
    input.toggleKeyboard()
    #expect(input.typing)
    input.draw(.studio(.watching))
    #expect(!input.typing)
    input.show(.controlling)
    input.toggleKeyboard()
    input.end()
    #expect(!input.typing)
  }

  @Test("the stage is told once each time the on-screen keyboard is asked for or goes, and not when it stays")
  func typingChangesAreTold() {
    let (input, _) = StageInput.controlling()
    let told = Recorder<Bool>()
    input.follow(for: told, StageFollower(keysChanged: { told.record(input.typing) }))
    input.toggleKeyboard()
    input.toggleKeyboard()
    input.keyboardHidden()
    input.toggleKeyboard()
    #expect(told.all == [true, false, true])
  }

  @Test("words dictated wait in the strip until Send")
  func dictationWaits() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("hello there")
    input.dictating(false)
    #expect(sent.all.isEmpty)
    input.sendTyped(returning: false)
    #expect(try sent.all == [text("hello there")])
  }

  @Test("Send and Return sends Return with nothing held too, and leaves a once on")
  func sendAndReturnGoesPlainly() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("ls")
    input.dictating(false)
    input.tapRow(.command)
    let before = sent.all.count
    input.sendTyped(returning: true)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftCommand, false), text("ls"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false),
        .key(KeyCode.leftCommand, true, .command),
      ]
    )
    #expect(input.row.latches[.command] == .once)
  }

  @Test("Send while an input method composes sends nothing, and the whole draft goes once the word is chosen")
  func sendWhileComposing() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("hello ")
    input.dictating(false)
    input.compose("にほん", selected: 3..<3)
    #expect(!input.typed.sends)
    input.sendTyped(returning: true)
    #expect(sent.all.isEmpty)
    input.compose("にほんご", selected: 4..<4)
    input.commitComposing()
    #expect(sent.all.isEmpty)
    input.sendTyped(returning: false)
    #expect(try sent.all == [text("hello にほんご")])
  }

  @Test("the strip shows a word being chosen in the middle of the draft where it stands")
  func composingInReadingOrder() {
    let (input, _) = StageInput.controlling()
    input.dictating(true)
    input.type("ab")
    input.dictating(false)
    input.selectTyped(1..<1)
    input.compose("かな", selected: 2..<2)
    #expect(input.typed.beforeComposing == "a")
    #expect(input.typed.composing == "かな")
    #expect(input.typed.afterComposing == "b")
  }

  @Test("a draft that would press a key partway or lose a character is refused whole, kept, and sends nothing")
  func refusedDrafts() {
    for draft in ["A\nB", "A\tB", "A\n", "A\r", "A\r\n", "\u{7}", "A\u{FFFC}"] {
      for returning in [false, true] {
        let (input, sent) = StageInput.controlling()
        input.dictating(true)
        input.type(draft)
        input.dictating(false)
        input.sendTyped(returning: returning)
        #expect(sent.all.isEmpty)
        #expect(input.typed.waiting == draft)
      }
    }
  }

  @Test("a clean draft goes with no Return on Send, and exactly one on Send and Return")
  func cleanDraftReturns() throws {
    for returning in [false, true] {
      let (input, sent) = StageInput.controlling()
      input.dictating(true)
      input.type("make test")
      input.dictating(false)
      input.sendTyped(returning: returning)
      let enter = try [InputMessage.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
      #expect(try sent.all == [text("make test")] + (returning ? enter : []))
    }
  }

  @Test("a one-letter draft sent with ⌘ held on a hardware keyboard types the letter, then ⌘ goes down again")
  func heldCommandDraftLetter() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("q")
    input.dictating(false)
    _ = input.began(.test(0xE3, 1 << 20, ""))
    let before = sent.all.count
    input.sendTyped(returning: false)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftCommand, false), text("q"), .key(KeyCode.leftCommand, true, .command),
      ]
    )
  }

  @Test("dictation never fixes text already sent, so Clear after its fix deletes nothing on the Mac")
  func dictationLeavesSentText() throws {
    let delete = try InputMessage.key(KeyCode.delete, true)
    let (input, sent) = StageInput.controlling()
    input.type("hello ")
    input.dictating(true)
    input.typeReplacing(0..<6, with: "Hello ")
    input.clearTyped()
    input.type("one ")
    input.sendTyped(returning: false)
    input.typeReplacing(0..<4, with: "One ")
    input.clearTyped()
    #expect(!sent.all.contains(delete))
  }
}
