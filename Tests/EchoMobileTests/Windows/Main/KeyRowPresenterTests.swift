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

  @Test("a key tapped while watching says keys go once control is taken, with Take Control unless reconnecting")
  func watchingTip() {
    let tip = KeyRowPresenter.watchingTip(mac: "Studio", canTake: true)
    #expect(tip.words == KeyRowWords.keysGoOnceTaken("Studio"))
    #expect(tip.open == MenuBarWords.takeControl)
    #expect(tip.action == .takeControl)
    #expect(KeyRowPresenter.watchingTip(mac: "Studio", canTake: false).open == nil)
  }

  @Test("a Paste whose read wasn't allowed points to Settings instead")
  func pasteUnreadableTip() {
    let tip = KeyRowPresenter.pasteMissedTip(.unreadable, here: .iPhone, mac: "Studio")
    #expect(tip.open == "Open Settings")
    #expect(tip.action == .openSystemSettings)
  }

  @Test("a Paste whose files weren't ready, or couldn't be kept here, says so and to paste again, not to open Settings")
  func pasteNotReadyTip() {
    let late = KeyRowPresenter.pasteMissedTip(.notReady, here: .iPad, mac: "Studio")
    #expect(late.words == "Your copy wasn't ready on this iPad yet, so nothing was pasted. Paste again in a moment.")
    #expect(late.action == .pasteMacCopy)
    let full = KeyRowPresenter.pasteMissedTip(.notCopied, here: .iPhone, mac: "Studio")
    #expect(full.words == "Echo couldn't keep your copy on this iPhone, so nothing was pasted. Paste again.")
    #expect(full.action == .pasteMacCopy)
    let onMac = ViewerWords.pasteMissed(.notReady, here: .mac, mac: "Studio")
    #expect(!onMac.contains("Settings"))
  }

  @Test("the tip about pasting stands over the row while the stage shows it")
  func pasteTip() {
    #expect(KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true).tip == nil)
    let tip = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, tip: KeyRowPresenter.pasteTip).tip
    #expect(tip?.words == "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.")
    #expect(tip?.open == "Open Settings")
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
    let paused = KeyRowPresenter.strip(shown("hi", note: .paused), mac: "Studio", sending: true, offersLine: true)
    #expect(paused?.note == "The picture is paused. What you type waits here.")
    #expect(paused?.canSend == false)
  }

  @Test("sends that may not have reached the Mac show apart from what is typed, from their start, with their Return")
  func attempts() {
    var typed = shown("C")
    typed.attempts = [.init(text: "rm -rf build", returned: true), .init(text: "B", returned: false)]
    let strip = KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.waiting == "C")
    #expect(
      strip?.attempts == [
        TypingStripAttempt(text: "rm -rf build", detail: "May not have reached Studio. Return was asked for too."),
        TypingStripAttempt(text: "B", detail: "May not have reached Studio."),
      ]
    )
    #expect(strip?.canEdit == false)
    typed.waiting = ""
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)?.canEdit == true)
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)?.hasText == false)
  }

  @Test("sends that may not have reached the Mac are hidden with everything else in a password field")
  func attemptsHiddenInPasswordField() {
    var typed = shown("")
    typed.attempts = [.init(text: "my notes", returned: false)]
    typed.secret = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true)?.attempts.isEmpty == true)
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
    #expect(empty.modes?.canSwitch == true)
    typed.waiting = "hello"
    typed.note = .moved
    let moved = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(moved.send == KeyRowWords.insertHere)
    #expect(moved.sendAndReturn == KeyRowWords.insertHereAndReturn)
    #expect(moved.modes?.canSwitch == false)
  }

  @Test("with the keyboard down nothing offers Live or Line, and the strip shows only for what waits")
  func noModesWithoutKeyboard() {
    var typed = shown("")
    typed.line = true
    #expect(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true) == nil)
    #expect(KeyRowPresenter.strip(shown("hi"), mac: "Studio", sending: true, offersLine: true)?.modes == nil)
  }

  @Test("spoken words waiting outside Line take the field with Discard leading, named as Line's two circles are")
  func spokenWordsShareLineWords() throws {
    let words = try #require(
      KeyRowPresenter.strip(shown("and push it"), mac: "Studio", sending: true, offersLine: true)
    )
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
    let line = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(line.send == words.send)
    #expect(line.sendAndReturn == words.sendAndReturn)
    #expect(line.leadsWithSwitch)
    #expect(!line.leadsWithDiscard)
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
    #expect(words.leadsWithDiscard)
    #expect(words.placeholder.isEmpty)
  }

  @Test("with Line Typing on the keyboard brings Live and Line as the Mac was last left")
  func lineTypingOnOffersTheChoice() throws {
    var typed = shown("")
    typed.keyboardUp = true
    let live = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(live.modes?.lineOn == false)
    #expect(live.modes?.canSwitch == true)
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
    #expect(held.modes?.canSwitch == false)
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

  @Test("a password field hides the field and the switch, leaving its note")
  func passwordFieldLeavesTheNote() throws {
    var typed = shown("")
    typed.secret = true
    typed.keyboardUp = true
    let hidden = try #require(KeyRowPresenter.strip(typed, mac: "Studio", sending: true, offersLine: true))
    #expect(!hidden.showsRow)
    #expect(hidden.note != nil)
  }

}
