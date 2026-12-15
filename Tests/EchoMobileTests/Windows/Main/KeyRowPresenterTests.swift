import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowPresenterTests {
  private func cap(_ key: KeyRowKey, in state: KeyRowState) throws -> KeyRowCap {
    try #require(state.caps([key]).first)
  }

  private func shown(_ waiting: String, composing: String = "", note: HeldText.Note? = nil) -> TypingShown {
    var shown = TypingShown()
    shown.waiting = waiting
    shown.composing = composing
    shown.note = note
    return shown
  }

  @Test("More is four squares, filled while the shortcut keys show, and reads whether they do")
  func moreSwaps() throws {
    let closed = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(try cap(.more, in: closed).value == "Hidden")
    #expect(try cap(.more, in: closed).face == .more)
    #expect(try !cap(.more, in: closed).isOn)
    let open = KeyRowPresenter.state(KeyRowPresses.Shown(swapped: true), isEnabled: true)
    #expect(try cap(.more, in: open).name == "More Keys")
    #expect(try cap(.more, in: open).value == "Shown")
    #expect(try cap(.more, in: open).isOn)
    #expect(open.swapped)
    #expect(open.middle == closed.middle)
  }

  @Test("on the swapped row All Keys shows a list and no key's glyph shows twice, More's squares among them")
  func swappedGlyphsDiffer() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(swapped: true), isEnabled: true)
    let symbols = state.caps(state.shortcuts + state.right)
      .compactMap { cap -> String? in
        guard case .symbol(let name) = cap.face else {
          return nil
        }
        return name
      }
    #expect(try cap(.allKeys, in: state).face == .symbol("list.bullet"))
    #expect(try cap(.allKeys, in: state).name == "All Keys")
    #expect(try cap(.more, in: state).face == .more)
    #expect(Set(symbols).count == symbols.count)
    #expect(!symbols.contains("square.grid.2x2"))
  }

  @Test("Paste is a key like the others, its glyph on its face and its name read")
  func pasteKey() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(try cap(.paste, in: state).face == .symbol(KeyRowSymbols.paste))
    #expect(try cap(.paste, in: state).name == "Paste")
    #expect(try cap(.paste, in: state).hint == "Pastes what you copied on this device, never the Mac's own copy")
  }

  @Test("a Paste that sent nothing says why, naming this device, and offers the Mac's own copy by name")
  func pasteMissedTip() {
    let phone = KeyRowPresenter.pasteMissedTip(.marked, here: .iPhone, mac: "Studio")
    #expect(phone.words == "Its app marked the copy on this iPhone private, so Echo doesn't send it.")
    #expect(phone.open == "Paste from Studio")
    #expect(phone.action == .pasteMacCopy)
    let pad = KeyRowPresenter.pasteMissedTip(.nothing, here: .iPad, mac: "Studio")
    #expect(pad.words == "Nothing copied on this iPad to paste.")
    #expect(pad.action == .pasteMacCopy)
  }

  @Test("a Paste whose read wasn't allowed points to Settings instead")
  func pasteUnreadableTip() {
    let tip = KeyRowPresenter.pasteMissedTip(.unreadable, here: .iPhone, mac: "Studio")
    #expect(tip.open == "Open Settings")
    #expect(tip.action == .openSystemSettings)
  }

  @Test("every key Apple draws a symbol for shows it, with words only for the F-keys")
  func oneSetOfSymbols() {
    let expected: [KeyRowKey: String] = [
      .escape: KeyRowSymbols.escape, .tab: KeyRowSymbols.tab, .space: KeyRowSymbols.space,
      .returnKey: KeyRowSymbols.returnKey, .delete: KeyRowSymbols.delete, .forwardDelete: KeyRowSymbols.forwardDelete,
      .control: KeyRowSymbols.control, .option: KeyRowSymbols.option, .shift: KeyRowSymbols.shift,
      .command: KeyRowSymbols.command, .paste: KeyRowSymbols.paste, .home: KeyRowSymbols.home,
      .end: KeyRowSymbols.end,
    ]
    for (key, symbol) in expected {
      #expect(KeyRowPresenter.cap(key, shortcuts: []).face == .symbol(symbol))
    }
    #expect(KeyRowPresenter.cap(.function(5), shortcuts: []).face == .word("F5"))
    #expect(KeyRowSymbols.home == "arrow.up.to.line")
    #expect(KeyRowSymbols.end == "arrow.down.to.line")
  }

  @Test("the tip about pasting stands over the row while the stage shows it")
  func pasteTip() {
    #expect(KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true).tip == nil)
    let tip = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, tip: KeyRowPresenter.pasteTip).tip
    #expect(tip?.words == "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.")
    #expect(tip?.open == "Open Settings")
  }

  @Test("each modifier reads its latch, and is drawn with it")
  func latchValues() throws {
    let latches: [KeyRowKey: Latch] = [.control: .off, .option: .once, .command: .locked, .shift: .held]
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(latches: latches), isEnabled: true)
    let values = try [KeyRowKey.control, .option, .command, .shift].map { try cap($0, in: state).value }
    #expect(values == ["Off", "On for the next key", "Locked", "Held"])
    #expect(try cap(.command, in: state).latch == .locked)
    #expect(try cap(.escape, in: state).latch == nil)
  }

  @Test("the arrows' joystick offers the four arrows, each by its name")
  func joystickArrows() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    let joystick = try cap(.arrows, in: state)
    #expect(joystick.parts.map(\.key) == [.up, .down, .left, .right])
    #expect(joystick.parts.map(\.name) == ["Up Arrow", "Down Arrow", "Left Arrow", "Right Arrow"])
  }

  @Test("the shortcut keys are Undo, Copy, Select All, Find, Switch App, Spotlight and Screenshot, then All Keys")
  func shortcutKeys() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: false)
    let favorites: [KeyRowKey] = [
      .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
      .spotlight, .macCommand(.screenshot),
    ]
    #expect(state.shortcuts == favorites + [.allKeys])
    #expect(state.caps(state.shortcuts).count == state.shortcuts.count)
    #expect(!state.isEnabled)
  }

  @Test("a shortcut key shows its command's symbol, reads its name and keys, and its callout shows them, as Undo ⌘Z")
  func commandCap() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    let undo = try cap(.macCommand(.undo), in: state)
    #expect(undo.face == .symbol(KeyRowSymbols.command(.undo)))
    #expect(undo.name == "Undo")
    #expect(undo.keys == "⌘Z")
    #expect(undo.value == "Command Z")
    let shot = try cap(.macCommand(.screenshot), in: state)
    #expect(shot.keys == "⇧⌘4")
    #expect(try cap(.allKeys, in: state).name == "All Keys")
  }

  @Test("the list of every key shows only while open: favorites, commands, the Mac's keys, moving keys and F1 to F12")
  func allKeysList() throws {
    let closed = KeyRowPresenter.state(KeyRowPresses.Shown(swapped: true), isEnabled: true)
    #expect(closed.allKeys == nil)
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(swapped: true, allKeys: true), isEnabled: true)
    let list = try #require(state.allKeys)
    #expect(list.title == "All Keys")
    #expect(list.sections.map(\.title) == ["Favorites", "Commands", "Mac", "Moving", "Function Keys"])
    #expect(list.sections[0].keys.map(\.key) == KeyRowCatalog.standard.more)
    #expect(list.sections[1].keys.map(\.key) == KeyRowCommands.catalog.map(KeyRowKey.macCommand))
    let mac: [KeyRowKey] = [.spotlight, .missionControl, .appWindows, .showDesktop, .apps, .notificationCenter]
    #expect(list.sections[2].keys.map(\.key) == mac)
    #expect(list.sections[3].keys.map(\.key) == [.forwardDelete, .home, .end, .pageUp, .pageDown])
    let functions = (1...12)
      .map(KeyRowKey.function)
    #expect(list.sections[4].keys.map(\.key) == functions)
    #expect(list.favorites == KeyRowCatalog.standard.more)
  }

  @Test("the panel of the Mac's commands and the list of every key share one list of commands and their words")
  func commandsShared() throws {
    let list = KeyRowPresenter.allKeys(KeyRowChoice())
    let listed = list.sections[1].keys
    let items = KeyRowCommands.catalog.map(KeyRowPresenter.commandItem)
    #expect(listed.map(\.name) == items.map(\.name))
    #expect(listed.map(\.keys) == items.map(\.keys))
  }

  @Test("with no favorites the list starts at the commands")
  func noFavorites() {
    let row = KeyRowArrangement(left: [], middle: [.tab], more: [], arrows: true)
    let list = KeyRowPresenter.allKeys(KeyRowChoice(arrangement: row))
    #expect(list.sections.first?.title == "Commands")
  }

  @Test("the standard row leaves the left end free, esc, tab, ⌃ ⌥ ⇧ ⌘ and Paste in the middle, Keyboard last")
  func standardParts() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(state.left.isEmpty)
    #expect(state.middle == [.escape, .tab, .control, .option, .shift, .command, .paste])
    #expect(state.right == [.more, .arrows, .keyboard])
  }

  @Test("with the arrows hidden the right card is More and the Keyboard, and More swaps in All Keys alone")
  func arrowsHidden() {
    let row = KeyRowArrangement(left: [.escape], middle: [.tab], more: [], arrows: false)
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), choice: KeyRowChoice(arrangement: row), isEnabled: true)
    #expect(state.right == [.more, .keyboard])
    #expect(state.shortcuts == [.allKeys])
    #expect(state.caps([.up]).isEmpty)
  }

  @Test("with a hardware keyboard attached the Keyboard key leaves the right card, as no on-screen keyboard would come")
  func hardwareKeyboard() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, hardwareKeyboard: true)
    #expect(state.right == [.more, .arrows])
  }

  @Test("a shortcut of the person's shows its keys on its face and reads its name with its keys' names")
  func shortcutCap() throws {
    let shortcut = RowShortcut(id: "a", name: "Undo Word", modifiers: .option, key: .delete)
    let row = KeyRowArrangement(left: [], middle: [.shortcut("a"), .tab], more: [], arrows: true)
    let choice = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), choice: choice, isEnabled: true)
    let cap = try cap(.shortcut("a"), in: state)
    #expect(cap.face == .word("⌥⌫"))
    #expect(cap.name == "Undo Word")
    #expect(cap.value == "Option Delete")
  }

  @Test("where the middle rests and whether it slides once go to the row as they are")
  func restAndNudge() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, middleStart: .tab, nudges: true)
    #expect(state.middleStart == .tab)
    #expect(state.nudges)
  }

  @Test("Mission Control, App Windows and Notification Center say the gesture that does the same")
  func systemKeyHints() throws {
    let hinted = [KeyRowKey.missionControl, .appWindows, .notificationCenter]
      .map { KeyRowPresenter.cap($0, shortcuts: []).hint }
    let gestures = [
      "Or swipe up with three fingers on the screen", "Or swipe down with three fingers on the screen",
      "Or swipe in from the right edge with two fingers",
    ]
    #expect(hinted == gestures)
  }

  @Test("the Keyboard key shows the keyboard and reads Show Keyboard, and while it shows, the keyboard put away")
  func keyboardKey() throws {
    let hidden = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(try cap(.keyboard, in: hidden).face == .symbol(KeyRowSymbols.keyboard))
    #expect(try cap(.keyboard, in: hidden).name == "Show Keyboard")
    let shown = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, typing: true)
    #expect(try cap(.keyboard, in: shown).face == .symbol(KeyRowSymbols.hideKeyboard))
    #expect(try cap(.keyboard, in: shown).name == "Hide Keyboard")
  }

  @Test("the tip for a refused q names the modifiers on, as macOS writes them, and the Mac")
  func cutOffTip() {
    let lock = KeyRowPresenter.cutOffTip(.locks, modifiers: [.command, .control, .capsLock], mac: "Studio")
    #expect(lock.words == "With ⌃⌘ on, this would lock Studio's screen.")
    let out = KeyRowPresenter.cutOffTip(.logsOut, modifiers: [.shift, .command], mac: "Studio")
    #expect(out.words == "With ⇧⌘ on, this would log out of Studio.")
  }

  @Test("the strip shows only while text is held")
  func shows() {
    #expect(KeyRowPresenter.strip(TypingShown(), mac: "Studio", sending: true) == nil)
    let strip = KeyRowPresenter.strip(shown("hi", composing: "かな"), mac: "Studio", sending: true)
    #expect(strip?.waiting == "hi")
    #expect(strip?.composing == "かな")
    #expect(strip?.canSend == false)
    #expect(strip?.note == nil)
    #expect(KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: true)?.canSend == true)
  }

  @Test("a line break or tab in the strip's text shows by its symbol, and the note says to remove it")
  func stripShowsKeys() {
    let strip = KeyRowPresenter.strip(shown("ls\ncd\tx"), mac: "Studio", sending: true)
    #expect(strip?.waiting == "ls↵cd⇥x")
    #expect(strip?.note == "Remove the line break ↵ to send. It would press Return partway.")
    #expect(strip?.canSend == false)
  }

  @Test("while paused what is typed waits and Send waits, with the note that says so")
  func notes() {
    let paused = KeyRowPresenter.strip(shown("hi", note: .paused), mac: "Studio", sending: true)
    #expect(paused?.note == "The picture is paused. What you type waits here.")
    #expect(paused?.canSend == false)
  }

  @Test("sends that may not have reached the Mac show apart from what is typed, from their start, with their Return")
  func attempts() {
    var typed = shown("C")
    typed.attempts = [.init(text: "rm -rf build", returned: true), .init(text: "B", returned: false)]
    let strip = KeyRowPresenter.strip(typed, mac: "Studio", sending: true)
    #expect(strip?.waiting == "C")
    #expect(
      strip?.attempts == [
        TypingStripAttempt(text: "rm -rf build", detail: "May not have reached Studio. Return was asked for too."),
        TypingStripAttempt(text: "B", detail: "May not have reached Studio."),
      ]
    )
    #expect(strip?.canEdit == false)
    typed.waiting = ""
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)?.canEdit == true)
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)?.hasText == false)
  }

  @Test("sends that may not have reached the Mac are hidden with everything else in a password field")
  func attemptsHiddenInPasswordField() {
    var typed = shown("")
    typed.attempts = [.init(text: "my notes", returned: false)]
    typed.secret = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)?.attempts.isEmpty == true)
  }

  @Test("an input method's composition alone shows the strip, with nothing to send")
  func composingAlone() {
    let strip = KeyRowPresenter.strip(shown("", composing: "한"), mac: "Studio", sending: true)
    #expect(strip?.canSend == false)
  }

  @Test("Send waits while what is typed can't go to the Mac, as the window isn't key")
  func sendWaitsWhileNotSending() {
    let strip = KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: false)
    #expect(strip?.canSend == false)
  }

  @Test("in Line the strip shows with the keyboard up, says Insert and Insert and Return, and a placeholder")
  func lineWords() throws {
    var typed = shown("")
    typed.line = true
    typed.keyboardUp = true
    let empty = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true))
    #expect(empty.line)
    #expect(empty.placeholder == KeyRowWords.linePlaceholder("Studio"))
    #expect(empty.send == KeyRowWords.insert)
    #expect(empty.sendAndReturn == KeyRowWords.insertAndReturn)
    #expect(!empty.canSend)
    #expect(empty.modes?.canSwitch == true)
    typed.waiting = "hello"
    typed.note = .moved
    let moved = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true))
    #expect(moved.send == KeyRowWords.insertHere)
    #expect(moved.sendAndReturn == KeyRowWords.insertHereAndReturn)
    #expect(moved.modes?.canSwitch == false)
  }

  @Test("with the keyboard down nothing offers Live or Line, and the strip shows only for what waits")
  func noModesWithoutKeyboard() {
    var typed = shown("")
    typed.line = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true) == nil)
    #expect(KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: true)?.modes == nil)
  }

  @Test("spoken words waiting outside Line take the field with Discard leading, named as Line's two circles are")
  func spokenWordsShareLineWords() throws {
    let words = try #require(KeyRowPresenter.strip(shown("and push it"), mac: "Studio", sending: true))
    #expect(words.leadsWithDiscard)
    #expect(!words.leadsWithSwitch)
    #expect(words.showsField)
    #expect(words.discard == KeyRowWords.discard)
    #expect(words.send == KeyRowWords.insert)
    #expect(words.sendAndReturn == KeyRowWords.insertAndReturn)
    #expect(words.caret == nil)
    var typed = shown("and push it")
    typed.line = true
    typed.keyboardUp = true
    let line = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true))
    #expect(line.send == words.send)
    #expect(line.sendAndReturn == words.sendAndReturn)
    #expect(line.leadsWithSwitch)
    #expect(!line.leadsWithDiscard)
  }

  @Test("in Live with the keyboard up and nothing waiting only the switch shows, with no field")
  func liveShowsOnlyTheSwitch() throws {
    var typed = shown("")
    typed.keyboardUp = true
    let live = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true))
    #expect(live.leadsWithSwitch)
    #expect(!live.showsField)
    #expect(live.showsRow)
    #expect(live.placeholder.isEmpty)
  }

  @Test("Line's placeholder names the Mac as the field's label")
  func linePlaceholder() {
    #expect(KeyRowWords.linePlaceholder("Studio") == "Line for Studio")
  }

  @Test("with the keyboard up the caret stands where it is in what waits, at its end when unknown, and never past it")
  func caret() throws {
    var typed = shown("hello")
    typed.keyboardUp = true
    typed.line = true
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)).caret == 5)
    typed.caret = 2
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)).caret == 2)
    typed.caret = 9
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true)).caret == 5)
  }

  @Test("a password field hides the field and the switch, leaving its note")
  func passwordFieldLeavesTheNote() throws {
    var typed = shown("")
    typed.secret = true
    typed.keyboardUp = true
    let hidden = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true))
    #expect(!hidden.showsRow)
    #expect(hidden.note != nil)
  }

  @Test("in Line the left card's and the middle's keys go quiet; More, the arrows and the Keyboard key stay")
  func quietKeysInLine() throws {
    let live = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, typing: true)
    #expect(live.caps.allSatisfy { !$0.quiet })
    let line = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, typing: true, line: true)
    for key in line.left + line.middle {
      #expect(try cap(key, in: line).quiet)
    }
    for key in line.right {
      #expect(try !cap(key, in: line).quiet)
    }
    #expect(!line.middle.isEmpty)
  }

  @Test("⌘ offers VoiceOver no Show Commands and no hold hint while every command is turned off")
  func noShowCommandsWithoutCommands() throws {
    let shown = KeyRowPresses.Shown()
    let on = KeyRowPresenter.state(shown, isEnabled: true)
    var none = KeyRowChoice()
    none.commands = []
    let off = KeyRowPresenter.state(shown, choice: none, isEnabled: true)
    #expect(try cap(.command, in: on).commands == KeyRowWords.showCommands)
    #expect(try cap(.command, in: on).hint == KeyRowWords.hint(.command))
    #expect(try cap(.command, in: off).commands == nil)
    #expect(try cap(.command, in: off).hint == nil)
  }

  @Test("a row that doesn't send keeps every cap as it is, latches and saved labels too, and only stops sending")
  func disabledKeepsCaps() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.option, .shift, .command], key: .delete)
    let row = KeyRowArrangement(left: [], middle: [.shortcut("a"), .shift], more: [], arrows: false)
    let choice = KeyRowChoice(arrangement: row, shortcuts: [trash])
    let latches: [KeyRowKey: Latch] = [.shift: .locked]
    let on = KeyRowPresenter.state(KeyRowPresses.Shown(latches: latches), choice: choice, isEnabled: true)
    let off = KeyRowPresenter.state(KeyRowPresses.Shown(latches: latches), choice: choice, isEnabled: false)
    #expect(off.caps == on.caps)
    #expect(!off.isEnabled)
    let saved = off.caps([.shortcut("a")])
    #expect(saved.map(\.face) == [.word("⌥⇧⌘⌫")])
    #expect(saved.map(\.name) == ["⌥⇧⌘⌫"])
  }
}
