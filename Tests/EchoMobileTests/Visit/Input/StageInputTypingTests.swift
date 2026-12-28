import CoreGraphics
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

  // Input that has controlled Studio a while, so nothing that went as control began may still be on its way.
  private func settled(
    trackpad: Bool = false,
    clock: ManualClock = ManualClock(),
    typesLate: Bool = true
  ) -> (StageInput, Recorder<InputMessage>) {
    let made = StageInput.controlling(trackpad: trackpad, clock: clock, typesLate: typesLate)
    clock.advance(by: .seconds(2))
    return made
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

  @Test("in Live, text with a line break inside is kept apart, pressing no key, and what is typed next goes")
  func lineBreakInsideKeptApart() throws {
    let (input, sent) = StageInput.controlling()
    input.type("rm -rf build\nls")
    input.type("pwd")
    #expect(try sent.all == [text("pwd")])
    #expect(!input.typed.drafts)
    #expect(input.typed.attempts == [.init(text: "rm -rf build\nls", returned: false, reason: .refused)])
    input.editAttempt(0)
    #expect(input.typed.waiting == "rm -rf build\nls")
    #expect(!input.typed.sends)
  }

  @Test("a fix or a chosen word with a line break inside is kept apart in Live as well, in no field")
  func lineBreakHoweverWritten() {
    let ways: [(StageInput) -> Void] = [
      { input in
        input.type("ok")
        input.typeReplacing(0..<2, with: "a\nb")
      },
      { input in
        input.compose("a\nb", selected: 3..<3)
        input.commitComposing()
      },
    ]
    for write in ways {
      let (input, _) = StageInput.controlling()
      write(input)
      #expect(!input.typed.drafts)
      #expect(input.typed.attempts.map(\.text) == ["a\nb"])
    }
  }

  @Test("words waiting in Live keep waiting for Insert with what is typed after them, a line break among it")
  func waitingWordsStay() {
    let (input, sent) = StageInput.controlling()
    draft(input, "hello")
    input.type(" a\nb")
    #expect(sent.all.isEmpty)
    #expect(input.typed.waiting == "hello a\nb")
    #expect(input.typed.attempts.isEmpty)
  }

  @Test("Return over words that wait in Live inserts them with a Return, and the next one goes straight to the Mac")
  func returnInsertsWaiting() throws {
    let (input, sent) = StageInput.controlling()
    draft(input, "hello")
    input.type("\n")
    input.type("\n")
    let enter = try [InputMessage.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    #expect(try sent.all == [text("hello")] + enter + enter)
  }

  @Test("a line break spoken over words that wait in Live joins them, and inserts nothing")
  func spokenLineBreak() {
    let (input, sent) = StageInput.controlling()
    draft(input, "hello")
    input.dictating(true)
    input.type("\n")
    #expect(sent.all.isEmpty)
    #expect(input.typed.waiting == "hello\n")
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
    draft(input, "q")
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
    #expect(input.words.buffer.text.isEmpty)
  }

  @Test("what is typed in Live over a paused picture goes by itself as it is back, in no field, and typing goes on")
  func pausedTypingGoes() throws {
    let (input, sent) = settled()
    input.toggleKeyboard()
    input.type("l")
    input.draw(paused)
    let before = sent.all.count
    input.type("s")
    input.type("\n")
    #expect(input.typing)
    #expect(!input.typed.drafts)
    #expect(sent.all.count == before)
    input.draw(.studio(.controlling))
    let entered: [InputMessage] = try [.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    #expect(try Array(sent.all.dropFirst(before)) == [text("s")] + entered)
    #expect(!input.typed.holds)
    input.type("x")
    #expect(try sent.all.last == text("x"))
  }

  @Test("the keyboard's fix of a word typed over a pause still reaches it on the Mac once the picture is back")
  func pausedTypingIsFixed() throws {
    let (input, sent) = settled()
    input.draw(paused)
    input.type("teh")
    input.draw(.studio(.controlling))
    input.typeReplacing(1..<3, with: "he")
    let deleted: [InputMessage] = try [.key(KeyCode.delete, true), .key(KeyCode.delete, false)]
    #expect(try Array(sent.all.suffix(6)) == [text("teh")] + deleted + deleted + [text("he")])
  }

  @Test("a password typed over a paused picture goes nowhere and is kept nowhere")
  func pausedPassword() {
    let (input, sent) = StageInput.controlling()
    input.secret = true
    input.type("h")
    input.draw(paused)
    let before = sent.all.count
    input.type("unter22")
    input.typeDelete()
    input.focusStartsOver()
    input.draw(.studio(.controlling))
    input.secret = false
    #expect(sent.all.count == before)
    #expect(!input.typed.holds)
  }

  @Test("a password typed before the Mac could say its field is one is kept nowhere once it has")
  func passwordFoundLate() {
    let (input, _) = StageInput.controlling()
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.type("h")
    input.draw(paused)
    input.type("unter2")
    input.focusStartsOver()
    input.draw(.studio(.controlling))
    #expect(input.typed.attempts == [.init(text: "hunter2", returned: false, shown: "•••••••")])
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    #expect(input.typed.passwordCut)
    input.secret = false
    #expect(!input.typed.holds)
  }

  @Test("a name, ⇥ and a password typed over a pause show the password as dots, and for good once it is kept apart")
  func pausedNameAndPassword() {
    let clock = ManualClock()
    let (input, _) = settled(clock: clock)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.draw(paused)
    input.type("theis")
    input.type("\t")
    input.type("hunter2")
    #expect(input.words.hold.ahead?.shown == "theis\t•••••••")
    input.focusStartsOver()
    input.draw(.studio(.controlling))
    // An app that names its fields late names the name's, which the ⇥ never left.
    input.fieldHeard(Focus(window: nil, caret: nil, field: .unknown, turn: 0))
    clock.advance(by: .milliseconds(2500))
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    #expect(input.typed.attempts.map(\.shown) == ["theis\t•••••••"])
  }

  @Test("what is typed over a pause into a field the Mac can't name shows as dots, though it named the one before")
  func unnamedField() {
    let (input, _) = settled()
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.fieldHeard(Focus(window: nil, caret: nil, field: .unknown, turn: 2))
    input.draw(paused)
    input.type("hunter2")
    #expect(input.words.hold.ahead?.hides == true)
  }

  @Test("⇥, ⏎ and Esc pressed just before a pause may have left the field, and a letter may not")
  func keysLeaveField() throws {
    for code in [KeyCode.tab, KeyCode.returnKey, KeyCode.enter, KeyCode.escape, KeyCode.k] {
      let (input, _) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.send(try .key(code, true))
      input.draw(paused)
      input.type("hunter2")
      #expect(input.words.hold.ahead?.hides == (code != KeyCode.k))
    }
  }

  // What may leave text typed over a pause with nowhere known to go.
  enum Lost: CaseIterable {
    case focusMoved
    case beganAgain
    case clickedBefore
    case clickedThePause
    case touchedThePad
    case touchedThePicture
    case touchedDimmedKeys
    case pressedAnArrow
    case pressedPaste
    case commandWasLocked
    case lateIsDropped
    case onlyWatches
  }

  @Test(
    "text typed over a pause, where it would go elsewhere now, is kept apart, and typing goes on",
    arguments: Lost.allCases
  )
  func pausedTypingKeptApart(lost: Lost) throws {
    let clock = ManualClock()
    let (input, sent) = settled(trackpad: lost == .touchedThePad, clock: clock, typesLate: lost != .lateIsDropped)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.type("l")
    if lost == .clickedBefore {
      try click(input)
    }
    if lost == .commandWasLocked {
      input.tapRow(.command)
      input.tapRow(.command, at: .milliseconds(200))
      // Long enough ago that only its being held as control stops keeps what is typed next apart.
      clock.advance(by: .seconds(2))
    }
    input.draw(paused)
    input.type("s")
    switch lost {
    case .focusMoved: input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
    case .beganAgain: input.focusStartsOver()
    case .clickedThePause: _ = input.clickBegins(at: .zero, in: CGSize(width: 100, height: 100), by: .touch)
    case .touchedThePad, .touchedThePicture: input.fingerLanded(at: .zero)
    case .touchedDimmedKeys: input.row(.touchedDimmed, at: .zero)
    case .pressedAnArrow: _ = input.began(.test(0x50, 0, "UIKeyInputLeftArrow"))
    case .pressedPaste: _ = input.began(.test(0x19, 1 << 20, "v"))
    case .onlyWatches: input.draw(.studio(.watching))
    case .clickedBefore, .commandWasLocked, .lateIsDropped: break
    }
    let before = sent.all.count
    input.draw(.studio(.controlling))
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == [lost == .commandWasLocked ? "s" : "ls"])
    clock.advance(by: HeldText.restWithin)
    input.type("x")
    #expect(try sent.all.last == text("x"))
    #expect(!input.typed.drafts)
  }

  // When the Mac's focus moves over a silence just over a second, if it does; on an older Mac it needn't, as that one
  // drops what came late.
  enum OverSilence: CaseIterable {
    case beforeItsReplies
    case amongItsReplies
    case neverOnAnOlderMac
    case never
  }

  @Test(
    "what a silence just over a second may have lost, to a moved focus or an older Mac, is kept apart, and no more",
    arguments: OverSilence.allCases
  )
  func silenceJustOverASecond(moves: OverSilence) {
    let clock = ManualClock()
    var late = false
    let (input, _) = StageInput.controlling(
      clock: clock,
      typesLate: moves != .neverOnAnOlderMac,
      repliesLate: { late }
    )
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    clock.advance(by: .seconds(2))
    input.type("hello")
    clock.advance(by: .milliseconds(1100))
    for (isLate, moved) in [(true, OverSilence.beforeItsReplies), (false, .amongItsReplies)] {
      if moves == moved {
        input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
      }
      late = isLate
      input.draw(.studio(.controlling))
    }
    #expect(input.typed.attempts.map(\.text) == (moves == .never ? [] : ["hello"]))
    // The keyboard can still fix what is on the Mac.
    #expect(input.words.buffer.text == (moves == .never ? "hello" : ""))
  }

  @Test("the rest of what a pause kept apart is kept with it, its Return too, from any keyboard, and typing goes on")
  func restKeptApart() throws {
    let ways: [(StageInput) -> Void] = [
      { input in
        input.type("ld")
        input.type("\n")
      },
      { input in
        for press in [KeyPress.test(0x0F, 0, "l"), .test(0x07, 0, "d"), .test(0x28)] {
          _ = input.began(press)
          _ = input.ended(press)
        }
      },
      { input in
        input.tapRow(.space)
        input.tapRow(.delete)
        input.type("ld")
        input.tapRow(.returnKey)
      },
    ]
    for write in ways {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.draw(paused)
      input.type("wor")
      beginAgain(input)
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      let before = sent.all.count
      write(input)
      #expect(sent.all.count == before)
      #expect(input.typed.attempts == [.init(text: "world", returned: true)])
      #expect(!input.typed.drafts)
      try click(input)
      input.type("x")
      #expect(try sent.all.last == text("x"))
    }
  }

  @Test("what is typed as the picture is back again, or after a silence just over a second, joins what was kept apart")
  func restAfterNothing() {
    let clock = ManualClock()
    var late = false
    let gaps: [(StageInput) -> Void] = [
      { input in
        input.draw(paused)
        clock.advance(by: .seconds(5))
      },
      { input in
        clock.advance(by: .milliseconds(1100))
        late = true
        input.draw(.studio(.controlling))
        late = false
      },
    ]
    for gap in gaps {
      let (input, sent) = StageInput.controlling(clock: clock, repliesLate: { late })
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      clock.advance(by: .seconds(2))
      input.draw(paused)
      input.type("hello wor")
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
      clock.advance(by: .seconds(2))
      input.draw(.studio(.controlling))
      input.type("ld")
      gap(input)
      input.draw(.studio(.controlling))
      clock.advance(by: HeldText.restWithin / 2)
      input.type(" again")
      input.type("\n")
      #expect(sent.all.allSatisfy { $0 == .letGo(LetGo()) })
      #expect(input.typed.attempts == [.init(text: "hello world again", returned: true)])
    }
  }

  @Test("a word composed as the picture is back joins what the pause kept apart, while more of it comes in a second")
  func composedRest() {
    let clock = ManualClock()
    let (input, sent) = settled(clock: clock)
    input.draw(paused)
    input.type("今日は")
    beginAgain(input)
    let before = sent.all.count
    for word in ["い", "いい"] {
      clock.advance(by: HeldText.restWithin / 2)
      input.compose(word, selected: 0..<0)
    }
    clock.advance(by: HeldText.restWithin / 2)
    input.commitComposing()
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["今日はいい"])
  }

  @Test("the keyboard fixing what a pause kept apart, however late, changes it there, and nothing on the Mac")
  func keptIsFixed() throws {
    let clock = ManualClock()
    let (input, sent) = settled(clock: clock)
    input.draw(paused)
    input.type("t")
    beginAgain(input)
    let before = sent.all.count
    input.type("eh")
    clock.advance(by: .seconds(60))
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.typeReplacing(0..<2, with: "he")
    input.type(" ")
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["the "])
    clock.advance(by: .seconds(60))
    input.typeReplacing(3..<3, with: "end")
    #expect(try sent.all.dropFirst(before) == [text("end")])
    #expect(input.words.buffer.text == "end")
  }

  @Test("the keyboard fixing what a pause kept apart, once that is let go, deletes nothing on the Mac")
  func letGoIsNotFixed() throws {
    let ends: [(StageInput) -> Void] = [
      { $0.discardAttempt(0) },
      { input in
        input.editAttempt(0)
        input.clearTyped()
      },
    ]
    let delete = try InputMessage.key(KeyCode.delete, true)
    for end in ends {
      let (input, sent) = settled()
      input.draw(paused)
      input.type("t")
      beginAgain(input)
      input.type("eh")
      end(input)
      input.typeReplacing(0..<2, with: "he")
      #expect(!sent.all.contains(delete))
    }
  }

  @Test("a hardware keyboard's keys over a pause wait as the on-screen keyboard's do, each once, and none comes up")
  func hardwareKeysWait() throws {
    let (input, sent) = settled()
    input.draw(paused)
    let before = sent.all.count
    _ = input.began(.test(0xE1, 1 << 17))
    let typed: [KeyPress] = [
      .test(0x0F, 1 << 17, "L"), .test(0x16, 0, "s"), .test(0x1B, 0, "x"), .test(0x2A), .test(0x28),
    ]
    for press in typed {
      #expect(!input.began(press))
      #expect(!input.ended(press))
    }
    _ = input.ended(.test(0xE1))
    #expect(sent.all.count == before)
    input.draw(.studio(.controlling))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        text("Ls"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false),
      ]
    )
  }

  @Test("what a hardware keyboard typed just before a pause is kept apart with the rest of it, but a shortcut's letter")
  func hardwareKeysBeforePause() {
    let (input, _) = settled()
    input.tapRow(.command)
    let before: [KeyPress] = [
      .test(0x04, 0, "a"), .test(0x0F, 0, "l"), .test(0x04, 0, "a"), .test(0x2A), .test(0x16, 0, "s"),
    ]
    for press in before {
      _ = input.began(press)
      _ = input.ended(press)
    }
    input.draw(paused)
    _ = input.began(.test(0x28))
    beginAgain(input)
    #expect(input.typed.attempts.map(\.text) == ["ls"])
    #expect(input.typed.attempts.first?.returned == true)
  }

  @Test("over a pause a hardware key the on-screen keyboard's text input writes is typed once, and comes up there")
  func textInputWritesHardwareKeys() throws {
    let (input, sent) = settled()
    input.hardwareKeyboard = true
    input.toggleKeyboard()
    input.draw(paused)
    let press = KeyPress.test(0x0F, 0, "l")
    #expect(input.began(press))
    input.type("l")
    input.draw(.studio(.controlling))
    #expect(input.ended(press))
    #expect(try sent.all.last == text("l"))
  }

  @Test("the control shortcut over a pause does nothing on the Mac, so what is typed goes once control is back")
  func shortcutOverPause() throws {
    let (input, sent) = settled()
    input.draw(paused)
    input.type("ls")
    _ = input.began(.test(0x38, 1 << 20, "/"))
    input.draw(.studio(.controlling))
    #expect(try sent.all.last == text("ls"))
  }

  @Test("what is typed or composed over a pause goes by itself into the field a Tab sent just before it moved to")
  func tabBeforePause() throws {
    let ways: [(StageInput) -> Void] = [{ $0.type("ls") }, { $0.compose("ls", selected: 2..<2) }]
    for write in ways {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.type("\t")
      input.draw(paused)
      write(input)
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
      input.commitComposing()
      input.draw(.studio(.controlling))
      #expect(try sent.all.last == text("ls"))
    }
  }

  @Test("a word being composed as the focus moves over a pause is kept apart, once chosen or as a password field is it")
  func composedOverPause() {
    for field in [Focus.Field.text, .secret] {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.draw(paused)
      let before = sent.all.count
      input.compose("にほん", selected: 3..<3)
      input.fieldHeard(Focus(window: nil, caret: nil, field: field, turn: 2))
      input.draw(.studio(.controlling))
      input.commitComposing()
      #expect(sent.all.count == before)
      #expect(input.typed.attempts.map(\.text) == ["にほん"])
      #expect(!input.typed.drafts)
    }
  }

  @Test("what is typed right after a word composed over a pause was kept apart is kept with it")
  func restOfComposed() {
    let (input, sent) = settled()
    input.draw(paused)
    let before = sent.all.count
    input.compose("にほん", selected: 3..<3)
    beginAgain(input)
    input.commitComposing()
    input.type("ご")
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["にほんご"])
  }

  @Test("once a password field dropped a letter over a pause, what is typed after it in the next field is kept apart")
  func droppedLetterKeepsTheRest() {
    for letter in ["", "l"] {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.type("\t")
      input.draw(paused)
      input.commitComposing()
      if !letter.isEmpty {
        input.type(letter)
      }
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
      input.type("s")
      input.type("\n")
      let before = sent.all.count
      input.draw(.studio(.controlling))
      #expect((sent.all.count == before) == !letter.isEmpty)
      #expect(input.typed.attempts.map(\.text) == (letter.isEmpty ? [] : ["s"]))
    }
  }

  @Test("in a password field a pause kept letters from nothing goes, however late, but the Deletes that clear it there")
  func passwordRest() throws {
    let clock = ManualClock()
    let (input, sent) = settled(clock: clock)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    input.type("hun")
    input.draw(paused)
    input.type("te")
    input.draw(.studio(.controlling))
    let before = sent.all.count
    clock.advance(by: .seconds(60))
    input.type("r")
    _ = input.began(.test(0x07, 0, "d"))
    input.tapRow(.tab)
    _ = input.began(.test(0x28))
    input.type("\n")
    #expect(sent.all.count == before)
    // Too soon after the last letter to be more than a slip mended.
    input.typeDelete()
    input.type("2")
    #expect(input.typed.passwordCut)
    clock.advance(by: HeldText.slip)
    input.typeDelete()
    #expect(!input.typed.passwordCut)
    input.type("h")
    let deleted: [InputMessage] = try [.key(KeyCode.delete, true), .key(KeyCode.delete, false)]
    #expect(try Array(sent.all.dropFirst(before)) == deleted + deleted + [text("h")])
  }

  @Test("Delete held on a keyboard or the keys row goes on deleting in a password field a pause cut short")
  func passwordDeleteHeld() {
    let holds: [(StageInput) -> Void] = [
      { _ = $0.began(.test(0x2A)) },
      { $0.row(.press(.delete), at: .zero) },
    ]
    for press in holds {
      let (input, _) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.draw(paused)
      input.type("h")
      input.draw(.studio(.controlling))
      press(input)
      #expect(input.keys.repeats)
    }
  }

  @Test("neither the keypad's Enter nor Return with ⇧ or ⌥ submits what a pause left of a password till it is cleared")
  func passwordEnters() throws {
    let enters: [(press: KeyPress, code: UInt16, modifiers: Modifiers)] = [
      (.test(0x58, 0, "\u{3}"), KeyCode.enter, []),
      (.test(0x28, 1 << 17), KeyCode.returnKey, .shift),
      (.test(0x28, 1 << 19), KeyCode.returnKey, .option),
    ]
    for (press, code, modifiers) in enters {
      let clock = ManualClock()
      let (input, sent) = settled(clock: clock)
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.type("hun")
      input.draw(paused)
      input.type("t")
      input.draw(.studio(.controlling))
      let before = sent.all.count
      #expect(!input.began(press))
      #expect(!input.ended(press))
      #expect(sent.all.count == before)
      clock.advance(by: HeldText.slip)
      input.typeDelete()
      _ = input.began(press)
      #expect(try sent.all.last == .key(code, true, modifiers))
    }
  }

  @Test("a Return that is one of the person's own shortcuts submits nothing of a password a pause cut short either")
  func passwordOwnReturns() throws {
    for modifiers in [Modifiers(), .shift, .option] {
      let own = RowShortcut(id: "return", name: "", modifiers: modifiers, key: .returnKey)
      let clock = ManualClock()
      let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcuts: [own]), clock: clock)
      input.show(.controlling)
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.draw(paused)
      input.type("hun")
      input.draw(.studio(.controlling))
      let before = sent.all.count
      input.tapRow(.shortcut("return"))
      #expect(sent.all.count == before)
      clock.advance(by: HeldText.slip)
      input.typeDelete()
      input.tapRow(.shortcut("return"))
      #expect(try sent.all.contains(.key(KeyCode.returnKey, true, modifiers)))
    }
  }

  @Test("a shortcut or ⌥Delete goes to a password field a pause cut short, and what is typed after it goes as typed")
  func passwordSelectedAll() throws {
    let ways: [(StageInput) -> Void] = [
      { _ = $0.began(.test(0x04, 1 << 20, "a")) },
      { input in
        _ = input.began(.test(0x2A, 1 << 19))
        _ = input.ended(.test(0x2A, 1 << 19))
      },
      { input in
        input.tapRow(.command)
        input.type("a")
      },
    ]
    for press in ways {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.draw(paused)
      input.type("hun")
      input.draw(.studio(.controlling))
      let before = sent.all.count
      press(input)
      #expect(sent.all.count > before)
      #expect(!input.typed.passwordCut)
      _ = input.ended(.test(0x04, 1 << 20, "a"))
      input.type("h")
      #expect(try sent.all.last == text("h"))
    }
  }

  @Test("a password's letters that a pause may have lost are said and kept nowhere, from either keyboard")
  func passwordBeforePause() {
    let types: [(StageInput) -> Void] = [
      { $0.type("h") },
      { _ = $0.began(.test(0x0B, 0, "h")) },
    ]
    for type in types {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      type(input)
      input.draw(paused)
      beginAgain(input)
      #expect(input.typed.passwordCut)
      #expect(input.typed.attempts.isEmpty)
      let before = sent.all.count
      input.type("\n")
      #expect(sent.all.count == before)
    }
  }

  @Test("a letter a password field dropped over a pause is said, until the person clicks or the field is none")
  func passwordCutShows() throws {
    let ends: [(StageInput) throws -> Void] = [
      { try click($0) },
      { $0.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2)) },
    ]
    for end in ends {
      let (input, _) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.type("h")
      input.draw(paused)
      #expect(!input.typed.holds)
      input.type("i")
      #expect(input.typed.passwordCut && input.typed.holds)
      input.draw(.studio(.controlling))
      #expect(input.typed.passwordCut)
      try end(input)
      #expect(!input.typed.passwordCut)
    }
  }

  @Test("a password a pause cut short stays one as the person comes back to Echo, or presses ⌘ or ⌃ by itself")
  func passwordStaysCut() {
    let acts: [(StageInput) -> Void] = [
      { input in
        input.activeChanged(false)
        input.activeChanged(true)
      },
      { input in
        _ = input.began(.test(0xE3, 1 << 20))
        _ = input.ended(.test(0xE3))
      },
      { input in
        _ = input.began(.test(0xE0, 1 << 18))
        _ = input.ended(.test(0xE0))
      },
      { input in
        _ = input.began(.test(0xE3, 1 << 20))
        input.draw(paused)
        input.draw(.studio(.controlling))
        _ = input.ended(.test(0xE3))
      },
    ]
    for act in acts {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      input.draw(paused)
      input.type("hun")
      input.draw(.studio(.controlling))
      act(input)
      let before = sent.all.count
      input.type("\n")
      #expect(input.typed.passwordCut)
      #expect(sent.all.count == before)
    }
  }

  @Test("what a link gone quiet may have lost of a password is said, though Echo was only looked away from meanwhile")
  func pausedWhileAway() {
    let (input, _) = settled()
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    input.type("hun")
    input.activeChanged(false)
    input.draw(paused)
    input.focusStartsOver()
    input.activeChanged(true)
    input.draw(.studio(.controlling))
    #expect(input.typed.passwordCut)
  }

  @Test("what went of a password before a pause arrived, though the person looks elsewhere as the picture is back")
  func passwordWhileAway() {
    let (input, _) = settled()
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    input.type("hun")
    input.draw(paused)
    input.activeChanged(false)
    input.draw(.studio(.controlling))
    input.activeChanged(true)
    #expect(!input.typed.passwordCut)
  }

  @Test("letters typed right after a Tab, lost before the Mac named the field a password's, cut the password short")
  func passwordBeforeNamed() {
    let (input, sent) = settled()
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.type("theis")
    input.type("\t")
    input.type("hun")
    input.draw(paused)
    beginAgain(input)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    let before = sent.all.count
    input.type("ter2")
    input.type("\n")
    #expect(sent.all.count == before)
    #expect(input.typed.passwordCut)
    #expect(input.typed.attempts.isEmpty)
  }

  @Test("what was typed over a pause and discarded never goes")
  func discardAhead() {
    let (input, sent) = settled()
    input.draw(paused)
    let before = sent.all.count
    input.type("ls")
    input.discardAhead()
    input.draw(.studio(.controlling))
    #expect(sent.all.count == before)
    #expect(!input.typed.holds)
  }

  @Test("a shortcut's letter sent just before a pause is no text to keep")
  func shortcutKeptNowhere() {
    let (input, _) = StageInput.controlling()
    input.tapRow(.command)
    input.type("c")
    beginAgain(input)
    #expect(!input.typed.holds)
  }

  @Test("a line written after a click that a pause may have cost says that where it goes may have changed")
  func lineAfterLostClick() throws {
    let (input, _) = settled()
    try click(input)
    draft(input, "A")
    #expect(input.typed.note == nil)
    input.draw(paused)
    input.draw(.studio(.controlling))
    #expect(input.typed.note == .moved)
  }

  // A click goes to the Mac.
  private func click(_ input: StageInput) throws {
    for down in [true, false] {
      input.send(.click(try #require(Click(button: Click.primary, down: down, count: 1, x: 1, y: 1))))
    }
  }

  // The picture pauses, and the visit begins again on a new link, where what went just before may be lost.
  private func beginAgain(_ input: StageInput) {
    input.draw(paused)
    input.focusStartsOver()
    input.draw(.studio(.controlling))
  }

  // Writes `words`, which wait in the strip.
  private func draft(_ input: StageInput, _ words: String) {
    input.draft(words)
  }

  @Test("a line still waiting stays through a pause as it was, to insert where it was written for")
  func draftWaitsThroughPause() {
    let (input, sent) = settled()
    draft(input, "A")
    input.draw(paused)
    #expect(!input.typed.sends)
    let before = sent.all.count
    input.draw(.studio(.controlling))
    #expect(sent.all.count == before)
    #expect(input.typed.waiting == "A")
    #expect(input.typed.note == nil)
    #expect(input.typed.sends)
  }

  @Test("sends just before a pause a new link ends are kept apart with their Return, the unsent draft untouched")
  func sentBeforePauseKeptApart() {
    let (input, sent) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: true)
    draft(input, "B")
    input.sendTyped(returning: false)
    draft(input, "C")
    let before = sent.all.count
    beginAgain(input)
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
    beginAgain(input)
    input.editAttempt(0)
    #expect(input.typed.waiting == "A")
    #expect(input.typed.attempts == [.init(text: "C", returned: false, reason: .waits)])
    #expect(input.typed.note == .moved)
    let before = sent.all.count
    input.sendTyped(returning: false)
    #expect(try Array(sent.all.dropFirst(before)) == [text("A")])
    #expect(input.typed.waiting == "C")
    #expect(input.typed.attempts.isEmpty)
    #expect(input.typed.note == .moved)
  }

  @Test("keys and the row edit a line brought back, but for Tab, a shortcut and a password, which go to the Mac")
  func keysEditLineBroughtBack() throws {
    let row: [Int: KeyRowKey] = [0x28: .returnKey, 0x2A: .delete, 0x2B: .tab]
    let ways: [(StageInput, Int) -> Void] = [
      { input, usage in
        let press = KeyPress.test(usage, 0, usage == 0x2C ? " " : "")
        _ = input.began(press)
        _ = input.ended(press)
      },
      { input, usage in input.tapRow(row[usage] ?? .space) },
    ]
    for press in ways {
      let (input, sent) = settled()
      input.type("make")
      input.draw(paused)
      beginAgain(input)
      input.editAttempt(0)
      let before = sent.all.count
      press(input, 0x2A)
      press(input, 0x2C)
      press(input, 0x28)
      #expect(sent.all.count == before)
      #expect(input.typed.waiting == "mak ")
      press(input, 0x2B)
      let went = sent.all.dropFirst(before)
      #expect(try went.prefix(1) == [.key(KeyCode.tab, true)])
      #expect(input.typed.waiting == "mak ")
      input.tapRow(.command)
      press(input, 0x2C)
      #expect(input.typed.waiting == "mak ")
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      press(input, 0x2C)
      #expect(try sent.all.contains(.key(KeyCode.space, true)))
    }
  }

  @Test("a Return pressed over a pause its line had gone before, and lost there, goes as it is pressed again")
  func returnAgain() throws {
    let returns: [(StageInput) -> Void] = [
      { $0.type("\n") },
      { input in
        _ = input.began(.test(0x28))
        _ = input.ended(.test(0x28))
      },
    ]
    for press in returns {
      let (input, sent) = settled()
      input.draw(paused)
      press(input)
      beginAgain(input)
      #expect(input.typed.attempts.map(\.text) == ["\n"])
      let before = sent.all.count
      press(input)
      #expect(try sent.all.dropFirst(before) == [.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)])
      #expect(input.typed.attempts.map(\.text) == ["\n"])
    }
  }

  @Test("no key that writes, deletes or submits reaches the Mac behind a line a pause kept apart, or one brought back")
  func writingKeysStay() {
    let presses: [KeyPress] = [
      .test(0x17, 0, "t"), .test(0x17, 0, "t"), .test(0x2A, 1 << 19), .test(0x4C, 0, "UIKeyInputDelete"),
      .test(0x34, 1 << 19), .test(0x58, 0, "\u{3}"), .test(0x28, 1 << 17), .test(0x28, 1 << 19),
    ]
    let shortcuts = [
      RowShortcut(id: "return", name: "", modifiers: .shift, key: .returnKey),
      RowShortcut(id: "slash", name: "", modifiers: [], key: .character("/")),
    ]
    for edits in [false, true] {
      let clock = ManualClock()
      let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcuts: shortcuts), clock: clock)
      input.show(.controlling)
      clock.advance(by: .seconds(2))
      input.draw(paused)
      input.type("make tes")
      beginAgain(input)
      if edits {
        input.editAttempt(0)
      }
      let before = sent.all.count
      for press in presses {
        clock.advance(by: HeldText.restWithin - .milliseconds(1))
        _ = input.began(press)
        _ = input.ended(press)
      }
      input.tapRow(.forwardDelete)
      input.tapRow(.shortcut("return"))
      input.tapRow(.shortcut("slash"))
      #expect(sent.all.count == before)
      // A Return sends no line that has to be looked at first.
      #expect(input.typed.waiting == (edits ? "make test/" : ""))
      #expect(input.typed.attempts.map(\.text) == (edits ? [] : ["make test", "/"]))
    }
  }

  @Test("a key over a pause that would go as another keeps all typed there apart, with what it writes")
  func otherKeysOverPause() {
    let presses: [(press: KeyPress, kept: HeldText.Attempt)] = [
      (.test(0x58, 0, "\u{3}"), .init(text: "ls", returned: true)),
      (.test(0x28, 1 << 17), .init(text: "ls", returned: true)),
      (.test(0x2A, 1 << 19), .init(text: "l", returned: false)),
      (.test(0x4C, 0, "UIKeyInputDelete"), .init(text: "ls", returned: false)),
      (.test(0x34, 1 << 19), .init(text: "ls", returned: false)),
    ]
    for (press, kept) in presses {
      let (input, sent) = settled()
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.draw(paused)
      input.type("ls")
      _ = input.began(press)
      _ = input.ended(press)
      let before = sent.all.count
      input.draw(.studio(.controlling))
      #expect(sent.all.count == before)
      #expect(input.typed.attempts == [kept])
    }
  }

  @Test("a key typed as the picture is back while watching goes on to the system, and joins nothing kept apart")
  func watchingAfterPause() {
    let (input, _) = settled()
    input.draw(paused)
    input.type("ls")
    input.draw(.studio(.watching))
    #expect(input.began(.test(0x07, 0, "d")))
    #expect(input.typed.attempts.map(\.text) == ["ls"])
  }

  @Test("a line brought back that makes way for another keeps its place among the uncertain, with its Return")
  func uncertainStaysUncertain() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: true)
    draft(input, "C")
    beginAgain(input)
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
    beginAgain(input)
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
    beginAgain(input)
    input.dictating(true)
    input.type("hello")
    input.editAttempt(0)
    input.type(" world")
    #expect(input.typed.waiting == "A")
    input.dictating(false)
    input.dictating(true)
    input.type(" B")
    #expect(input.typed.waiting == "A B")
  }

  @Test("no line comes back into a password field")
  func passwordFieldTakesNoLine() {
    let (input, _) = StageInput.controlling()
    draft(input, "A")
    input.sendTyped(returning: false)
    beginAgain(input)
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
    beginAgain(input)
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

  @Test("the on-screen keyboard, if it was up, comes back after a look elsewhere or something over the picture")
  func keyboardComesBack() {
    let (input, _) = StageInput.controlling()
    input.toggleKeyboard()
    input.activeChanged(false)
    #expect(!input.typing)
    input.activeChanged(true)
    #expect(input.typing)
    input.cover(true)
    input.activeChanged(false)
    input.activeChanged(true)
    #expect(!input.typing)
    input.cover(false)
    #expect(input.typing)
    input.keyboardHidden()
    input.draw(.studio(.controlling))
    #expect(!input.typing)
    input.activeChanged(false)
    input.activeChanged(true)
    #expect(!input.typing)
  }

  @Test("back from another app the on-screen keyboard waits for the live picture, so nothing typed goes astray")
  func keyboardWaitsForThePicture() throws {
    let (input, _) = StageInput.controlling()
    input.toggleKeyboard()
    input.activeChanged(false)
    // The visit carried on, not drawn yet.
    try input.begin(#require(input.visit))
    input.draw(paused)
    input.activeChanged(true)
    #expect(!input.typing)
    input.draw(.studio(.controlling))
    #expect(input.typing)
  }

  @Test("the stage giving up the keys under a cover isn't the person hiding the on-screen keyboard, which comes back")
  func keyboardComesBackUncovered() {
    let (input, _) = StageInput.controlling()
    input.toggleKeyboard()
    input.cover(true)
    input.keyboardHidden()
    input.cover(false)
    #expect(input.typing)
  }

  @Test("an on-screen keyboard gone for a moment stays away once control ends, it is hidden, or a hardware one comes")
  func keyboardStaysAway() {
    let acts: [(StageInput) -> Void] = [
      { $0.draw(.studio(.watching)) },
      { $0.end() },
      { $0.toggleKeyboard() },
      { $0.hardwareKeyboard = true },
    ]
    for act in acts {
      let (input, _) = StageInput.controlling()
      input.toggleKeyboard()
      input.cover(true)
      act(input)
      #expect(!input.keyboardAsked)
      input.cover(false)
      #expect(!input.typing)
    }
  }

  @Test("a hardware keyboard attached during a look elsewhere goes on writing Line's half-written line")
  func lineKeepsAttachedKeyboard() {
    let (input, _) = StageInput.controlling()
    input.toggleKeyboard()
    input.line = true
    input.type("half a li")
    input.activeChanged(false)
    input.hardwareKeyboard = true
    input.activeChanged(true)
    #expect(input.lineEdits)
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

  @Test("Send and Return sends Return with nothing held too, and leaves a once on")
  func sendAndReturnGoesPlainly() throws {
    let (input, sent) = StageInput.controlling()
    draft(input, "ls")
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
    draft(input, "hello ")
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
    draft(input, "ab")
    input.selectTyped(1..<1)
    input.compose("かな", selected: 2..<2)
    #expect(input.typed.beforeComposing == "a")
    #expect(input.typed.composing == "かな")
    #expect(input.typed.afterComposing == "b")
  }

  @Test("a draft that would press a key partway or lose a character is refused whole, kept, and sends nothing")
  func refusedDrafts() {
    for words in ["A\nB", "A\tB", "A\n", "A\r", "A\r\n", "\u{7}", "A\u{FFFC}"] {
      for returning in [false, true] {
        let (input, sent) = StageInput.controlling()
        draft(input, words)
        input.sendTyped(returning: returning)
        #expect(sent.all.isEmpty)
        #expect(input.typed.waiting == words)
      }
    }
  }

  @Test("a clean draft goes with no Return on Send, and exactly one on Send and Return")
  func cleanDraftReturns() throws {
    for returning in [false, true] {
      let (input, sent) = StageInput.controlling()
      draft(input, "make test")
      input.sendTyped(returning: returning)
      let enter = try [InputMessage.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
      #expect(try sent.all == [text("make test")] + (returning ? enter : []))
    }
  }

  @Test("a one-letter draft sent with ⌘ held on a hardware keyboard types the letter, then ⌘ goes down again")
  func heldCommandDraftLetter() throws {
    let (input, sent) = StageInput.controlling()
    draft(input, "q")
    _ = input.began(.test(0xE3, 1 << 20, ""))
    let before = sent.all.count
    input.sendTyped(returning: false)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftCommand, false), text("q"), .key(KeyCode.leftCommand, true, .command),
      ]
    )
  }
}
