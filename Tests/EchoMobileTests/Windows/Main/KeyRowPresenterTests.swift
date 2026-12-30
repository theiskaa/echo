import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowPresenterTests {
  private func shown(_ waiting: String, composing: String = "", note: HeldText.Note? = nil) -> TypingShown {
    var shown = TypingShown()
    shown.waiting = waiting
    shown.composing = composing
    shown.note = note
    return shown
  }

  @Test("words said and back to fix go by Send, as they do while the person talks, and by Insert Here once that moved")
  func saidIsSent() {
    var said = shown("two beds")
    said.said = true
    #expect(KeyRowPresenter.strip(said, mac: "Studio", sending: true, offersLine: false)?.send == "Send")
    said.note = .moved
    #expect(KeyRowPresenter.strip(said, mac: "Studio", sending: true, offersLine: false)?.send == "Insert Here")
  }

  @Test("a Paste that sent nothing says why, naming this device, and offers the Mac's own copy by name")
  func pasteMissedTip() {
    let phone = KeyRowPresenter.pasteMissedTip(.marked, here: .iPhone, mac: "Studio")
    #expect(phone.note.title == "Not pasted")
    #expect(phone.note.words == "The app you copied from keeps this private, so Echo doesn’t send it.")
    #expect(phone.note.action == "Paste from That Device")
    #expect(phone.action == .pasteMacCopy)
    let pad = KeyRowPresenter.pasteMissedTip(.nothing, here: .iPad, mac: "Studio")
    #expect(pad.note.words == "Nothing is copied on this iPad.")
    #expect(pad.action == .pasteMacCopy)
  }

  @Test("a Paste whose read wasn't allowed points to Settings instead")
  func pasteUnreadableTip() {
    let tip = KeyRowPresenter.pasteMissedTip(.unreadable, here: .iPhone, mac: "Studio")
    #expect(tip.note.action == "Open Settings")
    #expect(tip.action == .openSystemSettings)
  }

  @Test("a Paste whose files weren't ready, or couldn't be kept here, says so and to paste again, not to open Settings")
  func pasteNotReadyTip() {
    let late = KeyRowPresenter.pasteMissedTip(.notReady, here: .iPad, mac: "Studio")
    #expect(late.note.words == "Your copy wasn’t ready yet. Paste again in a moment.")
    #expect(late.action == .pasteMacCopy)
    let full = KeyRowPresenter.pasteMissedTip(.notCopied, here: .iPhone, mac: "Studio")
    #expect(full.note.words == "Echo couldn’t keep your copy on this iPhone. Paste again.")
    #expect(full.action == .pasteMacCopy)
    let onMac = ViewerWords.pasteMissed(.notReady, here: .mac, mac: "Studio")
    #expect(!onMac.contains("Settings"))
  }

  @Test("the tip about pasting stands over the row while the stage shows it")
  func pasteTip() {
    #expect(KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true).tip == nil)
    let tip = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, tip: KeyRowPresenter.pasteTip).tip
    #expect(tip?.note.title == "Paste without being asked")
    #expect(tip?.note.words == "Set Paste from Other Apps to Allow in Settings › Echo.")
    #expect(tip?.note.action == "Open Settings")
  }

  @Test("the tip for a refused q names the modifiers on, as macOS writes them, and the Mac")
  func cutOffTip() {
    let lock = KeyRowPresenter.cutOffTip(.locks, modifiers: [.command, .control, .capsLock], mac: "Studio")
    #expect(lock.note.title == "Not sent")
    #expect(lock.note.words == "With ⌃⌘ on, this would lock Studio’s screen.")
    let out = KeyRowPresenter.cutOffTip(.logsOut, modifiers: [.shift, .command], mac: "Studio")
    #expect(out.note.words == "With ⇧⌘ on, this would log out of Studio.")
  }

  @Test("the strip shows only while text is held")
  func shows() {
    #expect(KeyRowPresenter.strip(TypingShown(), mac: "Studio", sending: true, offersLine: true) == nil)
    let strip = KeyRowPresenter.strip(shown("hi", composing: "かな"), mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.waiting == "hi")
    #expect(strip?.composing == "かな")
    #expect(strip?.canSend == false)
    #expect(strip?.note == nil)
    #expect(KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: true, offersLine: true)?.canSend == true)
  }

  @Test("a line break or tab in the strip's text shows by its symbol, and the note says to remove it")
  func stripShowsKeys() {
    let strip = KeyRowPresenter.strip(shown("ls\ncd\tx"), mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.waiting == "ls↵cd⇥x")
    #expect(strip?.note == "Remove the line break ↵ to send. It would press Return partway.")
    #expect(strip?.canSend == false)
  }

  @Test("while paused what is typed waits and Send waits, with the note that says so")
  func notes() {
    var typed = shown("hi", note: .paused)
    typed.paused = true
    let paused = KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)
    #expect(paused?.note == "The picture is paused. What you type waits here.")
    #expect(paused?.canSend == false)
  }

  @Test("lines kept apart are said once: sends that may not have arrived, text that can't go, lines that wait")
  func attempts() {
    var typed = shown("C")
    typed.attempts = [
      .init(text: "D", returned: false, reason: .waits),
      .init(text: "a\nb", returned: false, reason: .refused),
      .init(text: "rm -rf build", returned: true),
      .init(text: "B", returned: false),
      .init(text: "E", returned: false, reason: .waits),
      .init(text: "c\nd", returned: false, reason: .refused),
      .init(text: "e\tf", returned: false, reason: .refused),
    ]
    let strip = KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.waiting == "C")
    #expect(
      strip?.attempts == [
        TypingStripAttempt(
          id: 2,
          text: "rm -rf build",
          heading: "May not have reached Studio",
          returned: "Return was asked for too."
        ),
        TypingStripAttempt(id: 3, text: "B"),
        TypingStripAttempt(
          id: 1,
          text: "a↵b",
          heading: "Remove the line break ↵ to send. It would press Return partway."
        ),
        TypingStripAttempt(id: 5, text: "c↵d"),
        TypingStripAttempt(id: 6, text: "e⇥f", heading: "Remove the tab ⇥ to send. It would press Tab partway."),
        TypingStripAttempt(id: 4, text: "E", heading: "Comes back next"),
        TypingStripAttempt(id: 0, text: "D"),
      ]
    )
    typed.waiting = ""
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)?.hasText == false)
  }

  @Test("sends that may not have reached the Mac are hidden with everything else in a password field")
  func attemptsHiddenInPasswordField() {
    var typed = shown("")
    typed.attempts = [.init(text: "my notes", returned: false)]
    typed.secret = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)?.attempts.isEmpty == true)
  }

  @Test("what is typed in Live over a paused picture is said to be unsent, apart from any field, a Return shown as ↵")
  func aheadShowsApart() throws {
    var typed = shown("")
    typed.keyboardUp = true
    typed.ahead = .init(text: "git push\n", returned: false)
    let strip = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: false, offersLine: false))
    #expect(strip.ahead == TypingStripAttempt(id: 0, text: "git push↵", heading: "Not sent yet"))
    #expect(!strip.showsRow)
  }

  @Test("what may be a password shows as dots, unsent or kept apart, and VoiceOver hears that it is hidden")
  func dots() throws {
    var typed = shown("")
    typed.ahead = .init(text: "theis\thunter2", returned: false, shown: "theis\t•••••••")
    typed.attempts = [.init(text: "hunter2", returned: true, shown: "•••••••")]
    let strip = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(strip.ahead?.text == "theis⇥•••••••")
    #expect(strip.ahead?.spoken == "theis⇥, the rest hidden, as it may be a password")
    #expect(strip.attempts.first?.text == "•••••••")
    #expect(strip.attempts.first?.spoken == "Hidden, as it may be a password. Return was asked for too.")
  }

  @Test("keys alone show as their signs, which VoiceOver names and no tap brings back to edit")
  func keysAlone() throws {
    var typed = shown("")
    typed.ahead = .init(text: "\u{8}", returned: false)
    typed.attempts = [
      .init(text: "\n\t ", returned: false),
      .init(text: " ", returned: false, shown: "•"),
      .init(text: "ls", returned: true),
    ]
    let strip = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(strip.ahead?.text == "⌫")
    #expect(strip.ahead?.keys == "Delete")
    #expect(strip.attempts.map(\.text) == ["↵⇥␣", "•", "ls"])
    #expect(strip.attempts.map { $0.keys == nil } == [false, false, true])
    let hidden = "Hidden, as it may be a password"
    #expect(
      strip.attempts.map(\.spoken) == ["Return, Tab, Space", hidden, "ls. Return was asked for too."]
    )
  }

  @Test("an input method's composition alone shows the strip, with nothing to send")
  func composingAlone() {
    let strip = KeyRowPresenter.strip(shown("", composing: "한"), mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.canSend == false)
  }

  @Test("Send waits while what is typed can't go to the Mac, as the window isn't key")
  func sendWaitsWhileNotSending() {
    let strip = KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: false, offersLine: true)
    #expect(strip?.canSend == false)
  }

  @Test("in Line the strip shows with the keyboard up, says Insert and Insert and Return, and a placeholder")
  func lineWords() throws {
    var typed = shown("")
    typed.line = true
    typed.keyboardUp = true
    let empty = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(empty.line)
    #expect(empty.placeholder == KeyRowWords.linePlaceholder("Studio"))
    #expect(empty.send == KeyRowWords.insert)
    #expect(empty.sendAndReturn == KeyRowWords.insertAndReturn)
    #expect(!empty.canSend)
    #expect(empty.leadsWithSwitch)
    typed.waiting = "hello"
    typed.note = .moved
    let moved = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(moved.send == KeyRowWords.insertHere)
    #expect(moved.sendAndReturn == KeyRowWords.insertHereAndReturn)
    #expect(!moved.leadsWithSwitch)
  }

  @Test("with the keyboard down nothing offers Live or Line, and the strip shows only for what waits")
  func noModesWithoutKeyboard() {
    var typed = shown("")
    typed.line = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true) == nil)
    #expect(KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: true, offersLine: true)?.modes == nil)
  }

  @Test("spoken words waiting outside Line take the whole row as a line does, their two circles named as Line's are")
  func spokenWordsShareLineWords() throws {
    let words = try #require(
      KeyRowPresenter.strip(shown("and push it"), mac: "Studio", sending: true, offersLine: true)
    )
    #expect(!words.leadsWithSwitch)
    #expect(words.showsField)
    #expect(words.discard == KeyRowWords.discard)
    #expect(words.send == KeyRowWords.insert)
    #expect(words.sendAndReturn == KeyRowWords.insertAndReturn)
    #expect(words.caret == nil)
    var typed = shown("and push it")
    typed.line = true
    typed.keyboardUp = true
    let line = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(line.send == words.send)
    #expect(line.sendAndReturn == words.sendAndReturn)
    #expect(!line.leadsWithSwitch)
  }

  @Test("the switch steps aside for spoken words in Live and for a word still being composed", arguments: ["hi", ""])
  func switchStepsAside(waiting: String) throws {
    var typed = shown(waiting, composing: waiting.isEmpty ? "한" : "")
    typed.keyboardUp = true
    let strip = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(strip.modes != nil)
    #expect(!strip.leadsWithSwitch)
    #expect(strip.showsField)
  }

  @Test("in Live with the keyboard up and nothing waiting only the switch shows, with no field")
  func liveShowsOnlyTheSwitch() throws {
    var typed = shown("")
    typed.keyboardUp = true
    let live = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(live.leadsWithSwitch)
    #expect(!live.showsField)
    #expect(live.showsRow)
    #expect(live.placeholder.isEmpty)
  }

  @Test("with Line Typing off the keyboard brings no Live or Line, and typing is Live")
  func lineTypingOffOffersNoChoice() throws {
    var typed = shown("")
    typed.keyboardUp = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: false) == nil)
    typed.waiting = "and push it"
    let words = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: false))
    #expect(words.modes == nil)
    #expect(!words.line)
    #expect(words.placeholder.isEmpty)
  }

  @Test("with Line Typing on the keyboard brings Live and Line as the Mac was last left")
  func lineTypingOnOffersTheChoice() throws {
    var typed = shown("")
    typed.keyboardUp = true
    let live = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(live.modes?.lineOn == false)
    #expect(live.leadsWithSwitch)
    typed.line = true
    let line = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(line.modes?.lineOn == true)
    #expect(line.line)
  }

  @Test("a line written before Line Typing went off stays in Line, held, until it is inserted or discarded")
  func lineTypingOffKeepsAWaitingLine() throws {
    var typed = shown("git push")
    typed.line = true
    typed.keyboardUp = true
    let held = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: false))
    #expect(held.line)
    #expect(!held.leadsWithSwitch)
    #expect(held.canSend)
    #expect(!typed.leavesLine)
    typed.waiting = ""
    #expect(typed.leavesLine)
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
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)).caret == 5)
    typed.caret = 2
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)).caret == 2)
    typed.caret = 9
    #expect(try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)).caret == 5)
  }

  @Test("a password field hides what waits, as its note says, and with nothing waiting says only that a pause cut it")
  func passwordFieldHidesWhatWaits() throws {
    var typed = shown("my notes")
    typed.secret = true
    typed.keyboardUp = true
    let hidden = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(!hidden.showsRow)
    #expect(hidden.note == KeyRowWords.typedHidden("Studio"))
    typed.waiting = ""
    typed.line = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true) == nil)
    typed.passwordCut = true
    let cut = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(cut.note == KeyRowWords.passwordCut("Studio"))
  }
}
