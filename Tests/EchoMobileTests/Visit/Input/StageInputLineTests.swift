import CoreGraphics
import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// Line: a line written here, with the keyboard's corrections, that reaches the Mac only by Insert or Insert and
/// Return.
@MainActor
struct StageInputLineTests {
  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  // Input controlling Studio with the keyboard up in Line, `copied` on the clipboard here and the person's own
  // `shortcuts`, and what it sent after.
  private func writing(copied: String? = nil, shortcuts: [RowShortcut] = []) -> (StageInput, () -> [InputMessage]) {
    var pasteboard = Pasteboard.empty
    pasteboard.changeCount = { 1 }
    pasteboard.hasText = { copied != nil }
    pasteboard.items = { copied == nil ? 0 : 1 }
    pasteboard.text = { copied }
    let (input, sent) = StageInput.kept(
      clipboard: MobileClipboard(pasteboard),
      choice: KeyboardChoice(shortcuts: shortcuts)
    )
    input.show(.controlling)
    input.events.lineKept = { true }
    input.toggleKeyboard()
    let before = sent.all.count
    return (input, { Array(sent.all.dropFirst(before)) })
  }

  @Test("in Line what is typed and corrected waits; Insert sends it with no Return, Insert and Return adds one")
  func insert() throws {
    let (input, sent) = writing()
    #expect(input.line)
    input.type("teh")
    input.typeReplacing(0..<3, with: "the")
    input.type(" cat")
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "the cat")
    input.sendTyped(returning: false)
    #expect(try sent() == [text("the cat")])
    input.type("ok")
    input.sendTyped(returning: true)
    #expect(try sent() == [text("the cat"), text("ok"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)])
  }

  @Test("a ⌘V in Line with nothing it can write says why, and nothing goes to the Mac")
  func pasteMissedInLine() {
    let (input, sent) = writing()
    var missed: [PasteMiss] = []
    input.events.pasteMissed = { missed.append($0) }
    input.paste()
    #expect(missed == [.nothing])
    #expect(sent().isEmpty)
    #expect(input.typed.waiting.isEmpty)
  }

  @Test("the keyboard's Return in Line inserts the line with no Return, and Delete never reaches the Mac")
  func returnInserts() throws {
    let (input, sent) = writing()
    input.type("ls")
    input.type("\n")
    #expect(try sent() == [text("ls")])
    input.typeDelete()
    input.typeDelete()
    input.type("\n")
    #expect(try sent() == [text("ls")])
  }

  @Test("after Insert a correction of the inserted word deletes nothing on the Mac")
  func insertedNotFixed() throws {
    let (input, sent) = writing()
    input.type("cat")
    input.sendTyped(returning: false)
    input.typeReplacing(0..<3, with: "cart")
    #expect(try sent() == [text("cat")])
    #expect(input.typed.waiting == "cart")
  }

  @Test("hardware keys that type or edit write the line; a shortcut with ⌘ or ⌃ still goes to the Mac")
  func hardwareKeys() {
    let (input, sent) = writing()
    input.hardwareKeyboard = true
    #expect(input.typing)
    #expect(input.began(.test(0x04, 0, "a")))
    #expect(input.ended(.test(0x04, 0, "a")))
    #expect(input.began(.test(0x19, 0x10_0000, "v")))
    #expect(input.ended(.test(0x19, 0x10_0000, "v")))
    #expect(input.began(.test(0x2A)))
    #expect(input.ended(.test(0x2A)))
    #expect(sent().isEmpty)
    _ = input.began(.test(0x2B, 0x10_0000))
    _ = input.ended(.test(0x2B, 0x10_0000))
    #expect(!sent().isEmpty)
  }

  @Test("a hardware keyboard attached with the line empty keeps Line's edits, so its Return reaches nothing")
  func attachedWithTheLineEmpty() {
    let (input, sent) = writing()
    input.hardwareKeyboard = false
    if !input.typing {
      input.toggleKeyboard()
    }
    input.hardwareKeyboard = true
    #expect(input.typing)
    _ = input.began(.test(0x28))
    _ = input.ended(.test(0x28))
    #expect(sent().isEmpty)
  }

  @Test("the row hidden with a key down in the line forgets it, so the key's next press in Live comes up on the Mac")
  func rowHiddenForgetsTheLine() {
    let (input, sent) = writing()
    input.row(.press(.delete), at: .zero)
    input.rowHidden()
    input.line = false
    input.row(.press(.delete), at: .seconds(1))
    input.row(.lift(.delete), at: .seconds(2))
    let all = sent()
    let deletes = all.compactMap { message -> Bool? in
      if case .key(let key) = message, key.code == KeyCode.delete { key.down } else { nil }
    }
    #expect(deletes.last == false)
  }

  @Test("a paste in Line writes what was copied here into the line and sends nothing")
  func pasteWrites() {
    let (input, sent) = writing(copied: "hello")
    input.paste()
    #expect(input.typed.waiting == "hello")
    #expect(sent().isEmpty)
  }

  @Test("a paste in Line counts as no paste on the Mac, so ⌘V in Live after still sends what was copied here")
  func pasteLeavesCopyUnread() throws {
    let (input, sent) = writing(copied: "hello")
    input.paste()
    input.sendTyped(returning: false)
    input.line = false
    input.paste()
    let messages = sent()
    let pasted = messages.contains { message in
      guard case .paste(let paste) = message else {
        return false
      }
      return paste.text.text == "hello"
    }
    #expect(pasted)
  }

  @Test("the row's Delete, Space and Return write a waiting line, and none of them reaches the Mac")
  func rowKeysWriteTheLine() throws {
    let (input, sent) = writing()
    input.type("lss")
    input.row(.press(.delete), at: .zero)
    input.row(.lift(.delete), at: .zero)
    input.row(.press(.space), at: .zero)
    input.row(.lift(.space), at: .zero)
    #expect(input.typed.waiting == "ls ")
    #expect(sent().isEmpty)
    input.row(.press(.returnKey), at: .zero)
    input.row(.lift(.returnKey), at: .zero)
    #expect(try sent() == [text("ls ")])
  }

  @Test("the row's Delete and Return after the line is empty stay with the line, and Return inserts nothing")
  func rowKeysAfterTheLineEmpties() {
    let (input, sent) = writing()
    input.type("a")
    for key in [KeyRowKey.delete, .delete, .returnKey, .escape, .tab] {
      input.row(.press(key), at: .zero)
      input.row(.lift(key), at: .zero)
    }
    #expect(sent().isEmpty)
    #expect(input.typed.waiting.isEmpty)
  }

  @Test("one of the person's own shortcuts on the row writes nothing in Line, and never reaches the Mac")
  func ownShortcutsStay() {
    let slash = RowShortcut(id: "slash", name: "", modifiers: [], key: .character("/"))
    let (input, sent) = writing(shortcuts: [slash])
    input.type("ls")
    input.tapRow(.shortcut("slash"))
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "ls")
  }

  @Test("⌘Delete, ⌘ with an arrow, Home and End on a hardware keyboard edit the line and never reach the Mac")
  func commandEditsStay() {
    let (input, sent) = writing()
    input.type("ls -la")
    for usage in [0x2A, 0x4C, 0x4F, 0x50, 0x51, 0x52, 0x4A, 0x4D] {
      #expect(input.began(.test(usage, 0x10_0000)))
      #expect(input.ended(.test(usage, 0x10_0000)))
    }
    #expect(sent().isEmpty)
  }

  @Test("the panel's Undo, Redo, Cut, Copy and Select All while writing a line never reach the Mac")
  func panelEditsStay() {
    let (input, sent) = writing()
    input.type("ls")
    for command in [MacCommand.undo, .redo, .cut, .copy, .selectAll] {
      input.row(.showCommands, at: .zero)
      input.row(.command(command), at: .zero)
    }
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "ls")
  }

  @Test("a control shortcut of ⌥ and a letter gives control back while Line owns the edits, writing nothing")
  func shortcutBeforeTheLine() {
    let shortcut = ControlShortcut(keyCode: 40, character: "k", modifiers: .option)
    let (input, _) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    input.events.toggle = { toggles.record(toggles.all.count) }
    input.show(.controlling)
    input.events.lineKept = { true }
    input.toggleKeyboard()
    input.type("a")
    #expect(!input.began(.test(0x0E, 0x8_0000, "k")))
    #expect(!input.ended(.test(0x0E, 0x8_0000, "k")))
    #expect(toggles.all.count == 1)
    #expect(input.typed.waiting == "a")
  }

  @Test("⌘Return on a keyboard inserts a waiting line with a Return after it; neither the Mac nor the system sees it")
  func commandReturnInserts() throws {
    let (input, sent) = writing()
    input.hardwareKeyboard = true
    input.type("ls")
    #expect(!input.began(.test(0x28, 0x10_0000)))
    #expect(!input.ended(.test(0x28, 0x10_0000)))
    #expect(try sent() == [text("ls"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)])
  }

  @Test("⌘Return sends nothing while a word is being chosen or the line's place may have moved, and keeps the line")
  func commandReturnWaits() throws {
    let (input, sent) = writing()
    input.hardwareKeyboard = true
    input.compose("にほん", selected: 3..<3)
    #expect(!input.began(.test(0x28, 0x10_0000)))
    _ = input.ended(.test(0x28, 0x10_0000))
    #expect(sent().isEmpty)
    input.type("ls")
    input.typedMayMove()
    #expect(!input.began(.test(0x58, 0x10_0000)))
    _ = input.ended(.test(0x58, 0x10_0000))
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "ls")
  }

  @Test("⌘Return with no line waiting goes to the Mac as any other shortcut does")
  func commandReturnWithNoLine() throws {
    let (input, sent) = writing()
    input.hardwareKeyboard = true
    _ = input.began(.test(0x28, 0x10_0000))
    _ = input.ended(.test(0x28, 0x10_0000))
    let down = try InputMessage.key(KeyCode.returnKey, true, .command)
    let messages = sent()
    #expect(messages.contains(down))
  }

  @Test("a line written for a field the Mac may have left goes by Return only once the person picks where")
  func returnWaitsAfterAMove() throws {
    let (input, sent) = writing()
    input.type("ls")
    input.typedMayMove()
    input.type("\n")
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "ls")
    input.sendTyped(returning: false)
    #expect(try sent() == [text("ls")])
  }

  @Test("a line deleted to nothing after the Mac's focus may have moved leaves nothing waiting, so Live sends at once")
  func emptiedLineForgetsTheMove() {
    let (input, sent) = writing()
    input.type("l")
    input.typedMayMove()
    input.typeDelete()
    input.line = false
    input.type("s")
    #expect(input.typed.waiting.isEmpty)
    #expect(!sent().isEmpty)
  }

  @Test("the line waits through a pause and the picture coming back, and Live is chosen again only once it is empty")
  func pauseAndModes() throws {
    let (input, sent) = writing()
    input.type("deploy")
    var paused = ViewerChromeState.studio(.controlling)
    paused.mode = .watching
    paused.canControl = false
    paused.controlReturns = true
    input.draw(paused)
    input.draw(.studio(.controlling))
    let messages = sent()
    #expect(messages.allSatisfy { $0 == .letGo(LetGo()) })
    #expect(input.typed.waiting == "deploy")
    let strip = try #require(KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true))
    #expect(!strip.leadsWithSwitch)
    input.clearTyped()
    let empty = try #require(KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true))
    #expect(empty.leadsWithSwitch)
  }

  @Test("Live is as before: each key goes as it is typed, and the strip offers Line while the keyboard is up")
  func live() throws {
    let (input, sent) = StageInput.controlling()
    input.toggleKeyboard()
    #expect(!input.line)
    input.type("a")
    #expect(try sent.all.last == text("a"))
    let strip = try #require(KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true))
    #expect(strip.modes?.lineOn == false)
    #expect(!strip.hasText)
    #expect(strip.note == nil)
  }

  @Test("the arrows' joystick dragged while a line waits sends no arrow to the Mac, and leaves none down")
  func joystickStaysWithTheLine() {
    let (input, sent) = writing()
    input.type("ls")
    input.row(.press(.arrows), at: .zero)
    input.row(.slide(CGSize(width: 80, height: 0)), at: .milliseconds(50))
    input.row(.slide(CGSize(width: 0, height: 80)), at: .milliseconds(100))
    input.row(.lift(.arrows), at: .milliseconds(150))
    input.row(.cancel(.arrows), at: .milliseconds(150))
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "ls")
  }

  @Test("the arrows' joystick held before a line began sends no arrow once the line waits")
  func joystickHeldBeforeTheLine() {
    let (input, sent) = writing()
    input.row(.press(.arrows), at: .zero)
    input.type("l")
    input.row(.slide(CGSize(width: 80, height: 0)), at: .milliseconds(50))
    input.row(.lift(.arrows), at: .milliseconds(100))
    #expect(sent().isEmpty)
    #expect(input.typed.waiting == "l")
  }

  @Test("an arrow the joystick held in Live comes up on the Mac as Line is chosen, and no other goes down")
  func joystickArrowUpAsTheLineBegins() throws {
    let (input, sent) = writing()
    input.line = false
    input.row(.press(.arrows), at: .zero)
    input.row(.slide(CGSize(width: 80, height: 0)), at: .milliseconds(50))
    #expect(try sent() == [.key(KeyCode.right, true)])
    input.line = true
    input.type("l")
    input.row(.slide(CGSize(width: 0, height: 80)), at: .milliseconds(100))
    #expect(try sent() == [.key(KeyCode.right, true), .key(KeyCode.right, false)])
    input.row(.lift(.arrows), at: .milliseconds(150))
    #expect(try sent() == [.key(KeyCode.right, true), .key(KeyCode.right, false)])
    #expect(input.typed.waiting == "l")
  }

  @Test("a key activated while a line waits leaves nothing behind, so its next press once the line is gone goes whole")
  func activateLeavesNoPress() throws {
    let (input, sent) = writing()
    input.type("ab")
    input.row(.activate(.delete), at: .zero)
    #expect(input.typed.waiting == "a")
    input.clearTyped()
    input.line = false
    input.tapRow(.delete)
    #expect(try sent() == [.key(KeyCode.delete, true), .key(KeyCode.delete, false)])
  }

  @Test("a hardware keyboard attached while a line waits keeps writing the line, its first key too")
  func attachedKeyboardWritesTheLine() {
    let (input, sent) = writing()
    input.type("ls")
    #expect(input.began(.test(0x04, 0, "a")))
    #expect(input.typing)
    #expect(input.ended(.test(0x04, 0, "a")))
    #expect(input.began(.test(0x28)))
    #expect(input.ended(.test(0x28)))
    #expect(sent().isEmpty)
  }

  @Test("a hardware keyboard writing a line still hears the Mac's focus, so a password field takes its keys straight")
  func attachedKeyboardHearsPasswords() throws {
    let (input, sent) = writing()
    input.type("ls")
    #expect(input.began(.test(0x04, 0, "a")))
    #expect(input.ended(.test(0x04, 0, "a")))
    #expect(input.focusWanted)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 0))
    #expect(!input.began(.test(0x05, 0, "b")))
    let keys = sent()
    #expect(try keys.contains(.key(KeyCode.b, true)))
  }

  @Test("a hardware key whose up went elsewhere into the line is forgotten, so its next press comes up on the Mac")
  func lineKeysForgottenOnRelease() throws {
    let (input, sent) = writing()
    input.type("ls")
    #expect(input.began(.test(0x2A)))
    input.leaveFront(in: CGSize(width: 400, height: 300))
    input.keyboardHidden()
    let before = sent()
    _ = input.began(.test(0x2A))
    _ = input.ended(.test(0x2A))
    #expect(try sent() == before + [.key(KeyCode.delete, true), .key(KeyCode.delete, false)])
  }

  @Test("Spotlight from the menu marks a waiting line as maybe moved, so Return no longer inserts it")
  func spotlightMovesTheLine() {
    let (input, sent) = writing()
    input.type("ls")
    input.sendCommand(KeyCode.space)
    let before = sent().count
    input.type("\n")
    #expect(sent().count == before)
    #expect(input.typed.waiting == "ls")
  }

  @Test(
    "More's Spotlight, pressed or activated, moves a waiting line too, so Return no longer inserts it",
    arguments: [KeyRowEvent.press(.spotlight), .activate(.spotlight)]
  )
  func rowSpotlightMovesTheLine(_ event: KeyRowEvent) {
    let (input, sent) = writing()
    input.type("ls")
    input.row(event, at: .zero)
    input.row(.lift(.spotlight), at: .zero)
    let before = sent().count
    input.type("\n")
    #expect(sent().count == before)
    #expect(input.typed.waiting == "ls")
  }

  @Test("a system action marks a waiting line as maybe moved, so Return no longer inserts it")
  func systemActionMovesTheLine() {
    let (input, sent) = writing()
    input.type("ls")
    input.systemAction(.missionControl)
    let before = sent().count
    input.type("\n")
    #expect(sent().count == before)
    #expect(input.typed.waiting == "ls")
  }

  @Test(
    "Line and a password field each tell the stage once as they change, never when set again, and the strip follows"
  )
  func lineAndSecretTold() {
    let (input, _) = StageInput.controlling()
    let told = Recorder<String>()
    let state = { "\(input.line) \(input.secret) \(input.typed.line) \(input.typed.secret)" }
    input.follow(for: told, StageFollower(keysChanged: { told.record(state()) }))
    defer { input.unfollow(for: told) }
    input.line = true
    input.line = true
    input.secret = true
    input.secret = true
    input.line = false
    input.secret = false
    #expect(
      told.all == [
        "true false true false", "true true true true", "false true false true", "false false false false",
      ]
    )
  }

  @Test("a word being chosen in Line as the field becomes a password waits chosen no more, and no line waits")
  func composingBecomesSecret() throws {
    let (input, sent) = writing()
    input.compose("cat", selected: 3..<3)
    #expect(input.typed.composing == "cat")
    #expect(input.lineWaits)
    input.secret = true
    #expect(input.typed.composing.isEmpty)
    #expect(input.typed.secret)
    #expect(!input.lineWaits)
    #expect(!input.lineEdits)
    #expect(sent().isEmpty)
  }

  @Test(
    "in Line, a word chosen after the field became a password field never joins the line waiting, and goes to the Mac"
  )
  func composingInSecret() throws {
    let (input, sent) = writing()
    input.type("cat")
    input.secret = true
    input.compose("pw", selected: 2..<2)
    #expect(input.typed.composing.isEmpty)
    input.commitComposing()
    input.compose("pw", selected: 2..<2)
    input.type("pw")
    #expect(input.typed.waiting == "cat")
    #expect(try sent() == [text("pw")])
  }

  @Test("in Line a Delete with nothing waiting goes to the Mac only while the field is a password field")
  func deleteInLineOnlyForSecret() throws {
    let (input, sent) = writing()
    input.typeDelete()
    #expect(sent().isEmpty)
    input.secret = true
    input.typeDelete()
    #expect(try sent().first == .key(KeyCode.delete, true))
    input.secret = false
    let before = sent().count
    input.typeDelete()
    #expect(sent().count == before)
  }

  @Test(
    "the visit ending in a password field, a line waiting, leaves Live, no password field and nothing waiting, and tells the stage"
  )
  func endingResetsLineAndSecret() {
    let (input, _) = writing()
    input.type("cat")
    input.secret = true
    input.type("pw")
    #expect(input.typed.waiting == "cat")
    let told = Recorder<String>()
    let state = { "\(input.typing) \(input.line) \(input.secret) \(input.typed.line) \(input.typed.secret)" }
    input.follow(for: told, StageFollower(keysChanged: { told.record(state()) }))
    defer { input.unfollow(for: told) }
    input.end()
    #expect(!input.typing)
    #expect(!input.line)
    #expect(!input.secret)
    #expect(!input.typed.line)
    #expect(!input.typed.secret)
    #expect(input.typed.waiting.isEmpty)
    #expect(input.typed.composing.isEmpty)
    #expect(!input.lineWaits)
    // Control stopping puts the keyboard away for a moment and the stage stops taking the keys; then the keyboard, Line
    // and the password field each end. The stage is told of each.
    #expect(
      told.all == [
        "false true true true true", "false true true true true", "false true true true true",
        "false false true false true",
        "false false false false false",
      ]
    )
  }

  @Test(
    "at the next visit after one ended in Line and a password field, the keyboard comes in Live with nothing waiting, and Line set then holds what is typed"
  )
  func nextVisitAfterEnding() throws {
    let (input, _) = writing()
    input.type("cat")
    input.secret = true
    input.end()
    let sent = Recorder<InputMessage>()
    input.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
    input.show(.controlling)
    input.events.lineKept = { false }
    input.toggleKeyboard()
    #expect(input.typing)
    #expect(!input.line)
    #expect(!input.secret)
    #expect(input.typed.waiting.isEmpty)
    input.type("hi")
    #expect(try sent.all.contains(text("hi")))
    input.line = true
    #expect(input.typed.line)
    input.type("ok")
    #expect(input.typed.waiting == "ok")
    #expect(try !sent.all.contains(text("ok")))
  }
}
