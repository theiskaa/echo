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
struct StageInputRowTests {
  private let clock = ManualClock()
  private let picture = CGSize(width: 100, height: 100)
  private let inside = CGPoint(x: 10, y: 10)
  // `UIKeyModifierFlags`' bits and HID usages, as UIKit gives them.
  private let shiftFlag = 1 << 17
  private let commandFlag = 1 << 20
  private let usageA = 0x04
  private let usageV = 0x19
  private let leftShift = 0xE1
  private let leftCommand = 0xE3

  // A clipboard under test, whose copy can change between taps: what is on it, its change count, whether it is
  // private, and the reads of it, which iOS may ask the person to allow, coming back with nothing where they refused.
  private final class Board {
    var text: String?
    var count = 1
    var isPrivate = false
    var refused = false
    var reads = 0

    init(_ text: String?) {
      self.text = text
    }

    func copy(_ text: String) {
      self.text = text
      count += 1
    }
  }

  // Input over a visit Studio lets this device control, whose messages are kept, with `text` copied here.
  private func controlling(
    copied text: String? = nil,
    isPrivate: Bool = false,
    refused: Bool = false
  ) -> (StageInput, Recorder<InputMessage>, Board) {
    let board = Board(text)
    board.isPrivate = isPrivate
    board.refused = refused
    var pasteboard = Pasteboard.empty
    pasteboard.changeCount = { board.count }
    pasteboard.isPrivate = { board.isPrivate }
    pasteboard.hasText = { board.text != nil }
    pasteboard.items = { board.text == nil ? 0 : 1 }
    pasteboard.text = {
      board.reads += 1
      return board.refused ? nil : board.text
    }
    let (input, sent) = StageInput.kept(clipboard: MobileClipboard(pasteboard), clock: clock)
    input.show(.controlling)
    return (input, sent, board)
  }

  @Test("the row's Paste reads what was copied here and sends it, then a plain ⌘V whatever is latched, then V's up")
  func paste() async throws {
    let (input, sent, _) = controlling(copied: "hello")
    input.tapRow(.option)
    let before = sent.all.count
    #expect(input.pasteFromRow() == .pasted)
    await eventually { sent.all.count == before + 2 }
    let text = try #require(ClipboardText("hello"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .paste(text), .key(KeyCode.v, false, .option),
      ]
    )
    #expect(input.row.latches[.option] == .once)
  }

  @Test("the row's Paste never reads a copy its app marked private, and sends nothing at all")
  func pastePrivate() async throws {
    let (input, sent, board) = controlling(copied: "secret", isPrivate: true)
    input.tapRow(.command)
    let before = sent.all.count
    #expect(input.pasteFromRow() == .missed(.marked))
    #expect(sent.all.count == before)
    #expect(board.reads == 0)
    #expect(input.row.latches[.command] == .once)
  }

  @Test("the row's Paste reads nothing and sends nothing when nothing was copied, and keeps the latch")
  func pasteNothingCopied() async {
    let (input, sent, board) = controlling()
    input.tapRow(.option)
    let before = sent.all.count
    #expect(input.pasteFromRow() == .missed(.nothing))
    #expect(sent.all.count == before)
    #expect(board.reads == 0)
    #expect(input.row.latches[.option] == .once)
  }

  @Test("the row's Paste sends nothing when the person doesn't allow the read, and keeps the latch")
  func pasteRefused() async {
    let (input, sent, board) = controlling(copied: "hello", refused: true)
    input.tapRow(.shift)
    let before = sent.all.count
    #expect(input.pasteFromRow() == .missed(.unreadable))
    #expect(sent.all.count == before)
    #expect(board.reads == 1)
    #expect(input.row.latches[.shift] == .once)
  }

  @Test("the row's Paste after typing a pause kept apart goes only as it is asked for again, or in a password field")
  func pasteAfterKept() {
    for (more, secret) in [("", false), ("h", false), ("", true)] {
      let (input, sent, board) = controlling(copied: "hunter2")
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
      input.draw(.studio(.controlling) { .reconnecting($0) })
      input.type("\t")
      input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
      input.draw(.studio(.controlling))
      input.type(more)
      input.secret = secret
      if !secret {
        #expect(input.pasteFromRow() == .afterKept)
        #expect(board.reads == 0)
        #expect(sent.all.allSatisfy { $0 == .letGo(LetGo()) })
        #expect(input.words.buffer.text.isEmpty)
      }
      #expect(input.pasteFromRow() == .pasted)
    }
  }

  @Test("the row's Paste sends nothing for text over the most that goes")
  func pasteTooLong() async {
    let (input, sent, _) = controlling(copied: String(repeating: "a", count: ClipboardText.longest + 1))
    #expect(input.pasteFromRow() == .missed(.tooLong))
    #expect(sent.all.isEmpty)
  }

  @Test("two row Pastes, A then B, each send their own copy with their own V down and up")
  func pasteTwoCopies() async throws {
    let (input, sent, board) = controlling(copied: "A")
    #expect(input.pasteFromRow() == .pasted)
    board.copy("B")
    #expect(input.pasteFromRow() == .pasted)
    await eventually { sent.all.count == 4 }
    let a = try #require(ClipboardText("A"))
    let b = try #require(ClipboardText("B"))
    #expect(
      try sent.all == [
        .paste(a), .key(KeyCode.v, false),
        .paste(b), .key(KeyCode.v, false),
      ]
    )
  }

  @Test("a row Paste of A then one refused for B sends A once, and nothing for B")
  func pasteThenRefused() async throws {
    let (input, sent, board) = controlling(copied: "A")
    #expect(input.pasteFromRow() == .pasted)
    board.copy("B")
    board.refused = true
    #expect(input.pasteFromRow() == .missed(.unreadable))
    let a = try #require(ClipboardText("A"))
    #expect(try sent.all == [.paste(a), .key(KeyCode.v, false)])
  }

  @Test("two hardware ⌘Vs in a row each send the copy their own paste read, never the other's")
  func hardwarePastesKeepTheirCopy() async throws {
    let (input, sent, board) = controlling(copied: "A")
    _ = input.began(.test(leftCommand, commandFlag))
    let before = sent.all.count
    #expect(input.began(.test(usageV, commandFlag, "v")))
    input.paste()
    #expect(input.ended(.test(usageV, commandFlag, "v")))
    board.copy("B")
    #expect(input.began(.test(usageV, commandFlag, "v")))
    input.paste()
    #expect(input.ended(.test(usageV, commandFlag, "v")))
    await eventually { sent.all.count == before + 4 }
    let a = try #require(ClipboardText("A"))
    let b = try #require(ClipboardText("B"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .paste(a), .key(KeyCode.v, false, .command),
        .paste(b), .key(KeyCode.v, false, .command),
      ]
    )
  }

  @Test("the row's Paste reads and sends nothing while a ⌘V held on the keyboard pastes, so every V down comes up")
  func rowPasteWhileHardwarePasteHeld() async throws {
    let (input, sent, board) = controlling(copied: "A")
    _ = input.began(.test(leftCommand, commandFlag))
    let before = sent.all.count
    #expect(input.began(.test(usageV, commandFlag, "v")))
    input.paste()
    await eventually { sent.all.count == before + 1 }
    board.copy("B")
    #expect(input.pasteFromRow() == .keyHeld)
    input.pasteMacCopy()
    #expect(board.reads == 1)
    #expect(input.ended(.test(usageV, commandFlag, "v")))
    await eventually { sent.all.count == before + 2 }
    let a = try #require(ClipboardText("A"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .paste(a), .key(KeyCode.v, false, .command),
      ]
    )
  }

  @Test("a held ⌘V that pasted reads nothing as it repeats, whatever is copied meanwhile, and its V still comes up")
  func hardwarePasteRepeatsAfterCopies() async throws {
    let (input, sent, board) = controlling(copied: "A")
    var missed: [PasteMiss] = []
    input.events.pasteMissed = { missed.append($0) }
    _ = input.began(.test(leftCommand, commandFlag))
    let before = sent.all.count
    #expect(input.began(.test(usageV, commandFlag, "v")))
    input.paste()
    #expect(board.reads == 1)
    board.copy("secret")
    board.isPrivate = true
    input.paste()
    board.isPrivate = false
    board.copy("B")
    input.paste()
    #expect(board.reads == 1)
    #expect(missed.isEmpty)
    #expect(input.ended(.test(usageV, commandFlag, "v")))
    #expect(input.began(.test(usageV, commandFlag, "v")))
    input.paste()
    #expect(input.ended(.test(usageV, commandFlag, "v")))
    await eventually { sent.all.count == before + 4 }
    let a = try #require(ClipboardText("A"))
    let b = try #require(ClipboardText("B"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .paste(a), .key(KeyCode.v, false, .command),
        .paste(b), .key(KeyCode.v, false, .command),
      ]
    )
  }

  @Test("a ⌘V of a new copy that can't go sends nothing, says why, and the next ⌘V pastes the Mac's own copy")
  func hardwarePasteMissed() async throws {
    let (input, sent, _) = controlling(copied: "secret", isPrivate: true)
    var missed: [PasteMiss] = []
    input.events.pasteMissed = { missed.append($0) }
    let before = sent.all.count
    input.paste()
    #expect(sent.all.count == before)
    #expect(missed == [.marked])
    input.paste()
    await eventually { sent.all.count == before + 2 }
    #expect(try Array(sent.all.dropFirst(before)) == [.key(KeyCode.v, true, .command), .key(KeyCode.v, false)])
    #expect(missed == [.marked])
  }

  @Test("a held ⌘V that pasted nothing pastes nothing as UIKit repeats it, not even the Mac's older copy")
  func hardwarePasteMissedRepeats() {
    let (input, sent, _) = controlling(copied: "secret", isPrivate: true)
    _ = input.began(.test(0xE3, 0x10_0000))
    #expect(input.began(.test(0x19, 0x10_0000, "v")))
    let before = sent.all.count
    input.paste()
    input.paste()
    input.paste()
    #expect(input.ended(.test(0x19, 0x10_0000, "v")))
    #expect(sent.all.count == before)
  }

  @Test("pasting from the Mac's clipboard sends a plain ⌘V and never reads this device's")
  func pasteMacCopy() async throws {
    let (input, sent, board) = controlling(copied: "here")
    input.tapRow(.shift)
    let before = sent.all.count
    input.pasteMacCopy()
    await eventually { sent.all.count == before + 2 }
    #expect(try Array(sent.all.dropFirst(before)) == [.key(KeyCode.v, true, .command), .key(KeyCode.v, false, .shift)])
    #expect(board.reads == 0)
  }

  @Test("the row's Paste does nothing while watching")
  func pasteWatching() {
    let (input, sent, board) = controlling(copied: "hello")
    input.show(.watching)
    let before = sent.all.count
    #expect(input.pasteFromRow() == .watching)
    #expect(sent.all.count == before)
    #expect(board.reads == 0)
  }

  @Test("the menu's Paste lets V up with no ⌘ when none is held, so the next click isn't a ⌘-click")
  func menuPasteUp() async throws {
    let (input, sent) = StageInput.controlling()
    input.paste()
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [.key(KeyCode.v, true, .command), .key(KeyCode.v, false)])
  }

  @Test("the menu's Switch Apps and Spotlight send ⌘ and their key alone, whatever the row has latched, and leave it")
  func menuCommandsIgnoreLatches() throws {
    for code in [KeyCode.tab, KeyCode.space] {
      let (input, sent) = StageInput.controlling()
      input.tapRow(.control)
      input.tapRow(.option, at: .seconds(1))
      input.tapRow(.shift, at: .seconds(2))
      let before = sent.all.count
      input.keys.sendCommand(code)
      #expect(
        try Array(sent.all.dropFirst(before)) == [
          .key(KeyCode.leftShift, false, [.control, .option]), .key(KeyCode.leftOption, false, .control),
          .key(KeyCode.leftControl, false), .key(KeyCode.leftCommand, true, .command), .key(code, true, .command),
          .key(code, false, .command), .key(KeyCode.leftCommand, false), .key(KeyCode.leftControl, true, .control),
          .key(KeyCode.leftOption, true, [.control, .option]),
          .key(KeyCode.leftShift, true, [.control, .option, .shift]),
        ]
      )
      #expect(input.row.latches[.shift] == .once)
    }
  }

  @Test("the row's ⌘ with a hardware V goes to the Mac as its own ⌘V, not on to the system")
  func rowCommandWithHardwareV() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    #expect(!input.began(.test(usageV, 0, "v")))
    #expect(try sent.all.last == .key(KeyCode.v, true, .command))
    #expect(!input.ended(.test(usageV, 0, "v")))
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.v, false, .command), .key(KeyCode.leftCommand, false)])
  }

  @Test("a hardware key goes with the row's latches, and its up lets a modifier held once go")
  func hardwareKeysJoinTheRow() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    _ = input.began(.test(usageA, 0, "a"))
    #expect(try sent.all.last == InputMessage.key(0x00, true, .command))
    #expect(input.row.latches[.command] == .once)
    _ = input.ended(.test(usageA, 0, "a"))
    #expect(try Array(sent.all.suffix(2)) == [.key(0x00, false, .command), .key(KeyCode.leftCommand, false)])
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a hardware ⇧ during Switch Apps steps the switcher back rather than picking an app")
  func hardwareShiftStepsBack() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    let before = sent.all.count
    _ = input.began(.test(leftShift, shiftFlag))
    input.slideSwitcher(by: SwitcherSlide.step)
    let both: Modifiers = [.command, .shift]
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftShift, true, both), .key(KeyCode.tab, true, both), .key(KeyCode.tab, false, both),
      ]
    )
    #expect(input.keys.isSwitching)
  }

  @Test("with a hardware ⌘ held, Switch Apps only taps Tab, and ⌘ comes up with the hardware key")
  func switchAppsUnderHardwareCommand() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftCommand, commandFlag))
    input.tapRow(.switchApps, at: .seconds(1))
    _ = input.ended(.test(leftCommand, commandFlag))
    #expect(
      try sent.all == [
        .key(KeyCode.leftCommand, true, .command), .key(KeyCode.tab, true, .command),
        .key(KeyCode.tab, false, .command),
        .key(KeyCode.leftCommand, false),
      ]
    )
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a tap that ends Switch Apps sends the pointer there and ⌘'s up, and no click")
  func clickPicksTheApp() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    let before = sent.all.count
    input.press(
      Click.primary,
      at: inside,
      in: picture,
      time: .seconds(1),
      by: .keyOrClick,
      reach: ClickCount.pointerReach
    )
    input.release(Click.primary, at: inside, in: picture)
    let after = Array(sent.all.dropFirst(before))
    #expect(after.count == 2)
    #expect(after.first.map { if case .pointer = $0 { true } else { false } } == true)
    #expect(try after.last == .key(KeyCode.leftCommand, false))
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a key typed after Switch Apps goes after ⌘'s up, so q types q rather than quitting the app picked")
  func keyAfterSwitchApps() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.switchApps)
    _ = input.began(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.leftCommand, false), .key(KeyCode.q, true)])
  }

  @Test("a click uses a modifier held once up at its up, and a scroll at its end")
  func clickAndScrollUseOnce() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.press(
      Click.primary,
      at: inside,
      in: picture,
      time: .seconds(1),
      by: .keyOrClick,
      reach: ClickCount.pointerReach
    )
    #expect(input.row.latches[.command] == .once)
    input.release(Click.primary, at: inside, in: picture)
    #expect(try sent.all.last == .key(KeyCode.leftCommand, false))
    input.tapRow(.shift, at: .seconds(2))
    input.scroll(CGPoint(x: 0, y: 5), phase: .began, at: inside, in: picture)
    input.scroll(CGPoint(x: 0, y: 5), phase: .changed, at: inside, in: picture)
    #expect(input.row.latches[.shift] == .once)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    #expect(try sent.all.last == .key(KeyCode.leftShift, false))
  }

  @Test("a held row key repeats on the stage's clock, and stops as its press is cancelled")
  func repeatsUntilCancelled() async throws {
    let (input, sent, _) = controlling()
    input.row(.press(.down), at: .zero)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    input.row(.cancel(.down), at: .seconds(1))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(try sent.all == [.key(KeyCode.down, true), .key(KeyCode.down, true), .key(KeyCode.down, false)])
  }

  @Test("a let go clears every latch and Switch Apps, and stops a row key repeating")
  func letGoClears() async throws {
    let (input, sent, _) = controlling()
    input.tapRow(.control)
    input.tapRow(.switchApps)
    input.row(.press(.pageDown), at: .seconds(1))
    await eventually { clock.sleeping == 1 }
    input.cover(true)
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(input.row.latches.values.allSatisfy { $0 == .off })
    await eventually { clock.sleeping == 0 }
    input.cover(false)
    let before = sent.all.count
    input.tapRow(.escape, at: .seconds(2))
    #expect(try Array(sent.all.dropFirst(before)) == [.key(KeyCode.escape, true), .key(KeyCode.escape, false)])
  }

  @Test("hiding the row lets up every row key still down, its latches too")
  func hidingLetsUp() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.row(.press(.left), at: .seconds(1))
    input.rowHidden()
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.left, false, .command), .key(KeyCode.leftCommand, false)])
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a held esc goes once")
  func heldEscGoesOnce() async throws {
    let (input, sent, _) = controlling()
    input.row(.press(.escape), at: .zero)
    #expect(clock.sleeping == 0)
    clock.advance(by: .seconds(5))
    input.row(.lift(.escape), at: .seconds(5))
    #expect(try sent.all == [.key(KeyCode.escape, true), .key(KeyCode.escape, false)])
  }

  @Test("a held arrow repeats")
  func heldArrowRepeats() async throws {
    let (input, sent, _) = controlling()
    input.row(.press(.left), at: .zero)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    input.row(.lift(.left), at: .seconds(1))
    #expect(try sent.all == [.key(KeyCode.left, true), .key(KeyCode.left, true), .key(KeyCode.left, false)])
    #expect(input.beat.count == 2)
  }

  @Test("a flick while another key repeats stops that repeat")
  func flickStopsRepeat() async throws {
    let (input, sent, _) = controlling()
    input.row(.press(.forwardDelete), at: .zero)
    await eventually { clock.sleeping == 1 }
    input.row(.press(.arrows), at: .milliseconds(100))
    input.row(.slide(CGSize(width: 20, height: 0)), at: .milliseconds(150))
    input.row(.lift(.arrows), at: .milliseconds(200))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    let right: [InputMessage] = [try .key(KeyCode.right, true), try .key(KeyCode.right, false)]
    #expect(try sent.all == [.key(KeyCode.forwardDelete, true)] + right)
  }

  @Test("nothing on the row goes while watching")
  func watching() {
    let (input, sent) = StageInput.controlling()
    input.draw(.studio(.watching))
    let before = sent.all.count
    input.tapRow(.escape)
    input.row(.press(.down), at: .zero)
    #expect(sent.all.count == before)
  }

  @Test("the card of the windows waits through a pause to open, but not once the person chose to watch meanwhile")
  func windowsWaited() {
    for watches in [false, true] {
      let (input, _) = StageInput.controlling()
      input.draw(.studio(.controlling) { .reconnecting($0) })
      input.toggleWindows()
      #expect(!input.row.windows)
      if watches {
        input.draw(.studio(.watching))
      }
      input.draw(.studio(.controlling))
      #expect(input.controlling && input.row.windows == !watches)
    }
  }

  @Test("the card of the windows opens in the room of a keyboard that would have come back with the picture")
  func windowsForTheKeyboard() {
    let (input, _) = StageInput.controlling()
    input.hardwareKeyboard = false
    input.typing = true
    input.cover(true)
    input.toggleWindows()
    input.cover(false)
    #expect(input.controlling && input.row.windows && !input.keyboardAsked)
  }
}
