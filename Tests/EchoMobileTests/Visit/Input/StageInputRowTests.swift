import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputRowTests {
  private let picture = CGSize(width: 100, height: 100)
  private let inside = CGPoint(x: 10, y: 10)
  // `UIKeyModifierFlags`' bits and HID usages, as UIKit gives them.
  private let shiftFlag = 1 << 17
  private let commandFlag = 1 << 20
  private let usageA = 0x04
  private let usageV = 0x19
  private let leftShift = 0xE1
  private let leftCommand = 0xE3

  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }

  // A tap on a key of the row, its lift a tenth of a second after it lands.
  private func tap(_ input: StageInput, _ rowKey: KeyRowKey, at time: Duration = .zero) {
    input.row(.press(rowKey), at: time)
    input.row(.lift(rowKey), at: time + .milliseconds(100))
  }

  private func press(_ usage: Int, _ flags: Int = 0, _ characters: String = "") -> KeyPress {
    KeyPress(usage: usage, flags: flags, characters: characters, time: .zero)
  }

  // Input over a visit Studio lets this device control, whose messages are kept, with `text` copied here; the reads of
  // it, which iOS may ask the person to allow, are counted, and come back with nothing where the person refused.
  private func controlling(
    clock: ManualClock = ManualClock(),
    copied text: String? = nil,
    isPrivate: Bool = false,
    refused: Bool = false,
    reads: Recorder<Int> = Recorder<Int>()
  ) -> (StageInput, Recorder<InputMessage>) {
    let pasteboard = Pasteboard(
      changeCount: { 1 },
      isPrivate: { isPrivate },
      hasText: { text != nil },
      text: {
        reads.record(1)
        return refused ? nil : text
      },
      put: { _ in }
    )
    let clipboard = MobileClipboard(pasteboard)
    let input = StageInput(clipboard: clipboard, choice: { KeyboardChoice() }, clock: clock)
    let sent = Recorder<InputMessage>()
    input.begin(VisitInput(clipboard: clipboard.reader(), send: { sent.record($0) }))
    input.show(.controlling)
    return (input, sent)
  }

  @Test("the row's Paste reads what was copied here and sends it, then ⌘V with the latched modifiers, then V's up")
  func paste() async throws {
    let (input, sent) = controlling(copied: "hello")
    tap(input, .option)
    input.pasteFromRow()
    await eventually { sent.all.count == 5 }
    let text = try #require(ClipboardText("hello"))
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, true, .option), .clipboard(text), key(KeyCode.v, true, [.command, .option]),
        key(KeyCode.v, false, .option), key(KeyCode.leftOption, false),
      ]
    )
    #expect(input.row.latches[.option] == .off)
  }

  @Test("the row's Paste never reads a copy its app marked private, and the ⌘V pastes what the Mac holds")
  func pastePrivate() async throws {
    let reads = Recorder<Int>()
    let (input, sent) = controlling(copied: "secret", isPrivate: true, reads: reads)
    input.pasteFromRow()
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [key(KeyCode.v, true, .command), key(KeyCode.v, false)])
    #expect(reads.all.isEmpty)
  }

  @Test("the row's Paste reads nothing and sends nothing when nothing was copied, and keeps the latch")
  func pasteNothingCopied() {
    let reads = Recorder<Int>()
    let (input, sent) = controlling(reads: reads)
    tap(input, .option)
    let before = sent.all.count
    input.pasteFromRow()
    #expect(sent.all.count == before)
    #expect(reads.all.isEmpty)
    #expect(input.row.latches[.option] == .once)
  }

  @Test("the row's Paste sends nothing when the person doesn't allow the read")
  func pasteRefused() {
    let reads = Recorder<Int>()
    let (input, sent) = controlling(copied: "hello", refused: true, reads: reads)
    input.pasteFromRow()
    #expect(sent.all.isEmpty)
    #expect(reads.all.count == 1)
  }

  @Test("the menu's Paste lets V up with no ⌘ when none is held, so the next click isn't a ⌘-click")
  func menuPasteUp() async throws {
    let (input, sent) = controlling()
    input.paste()
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [key(KeyCode.v, true, .command), key(KeyCode.v, false)])
  }

  @Test("the menu's Quit App, Switch Apps and Spotlight send ⌘ and their key alone, whatever the row has latched")
  func menuCommandsIgnoreLatches() throws {
    for code in [KeyCode.q, KeyCode.tab, KeyCode.space] {
      let (input, sent) = controlling()
      tap(input, .control)
      tap(input, .option, at: .seconds(1))
      tap(input, .shift, at: .seconds(2))
      let before = sent.all.count
      input.keys.sendCommand(code)
      #expect(
        try Array(sent.all.dropFirst(before)) == [
          key(KeyCode.leftCommand, true, .command), key(code, true, .command), key(code, false, .command),
          key(KeyCode.leftCommand, false),
        ]
      )
      #expect(input.row.latches[.shift] == .once)
    }
  }

  @Test("the row's ⌘ with a hardware V goes to the Mac as its own ⌘V, not on to the system")
  func rowCommandWithHardwareV() throws {
    let (input, sent) = controlling()
    tap(input, .command)
    #expect(!input.began(press(usageV, 0, "v")))
    #expect(try sent.all.last == key(KeyCode.v, true, .command))
    #expect(!input.ended(press(usageV, 0, "v")))
    #expect(try Array(sent.all.suffix(2)) == [key(KeyCode.v, false, .command), key(KeyCode.leftCommand, false)])
  }

  @Test("a hardware key goes with the row's latches, and its up lets a modifier held once go")
  func hardwareKeysJoinTheRow() throws {
    let (input, sent) = controlling()
    tap(input, .command)
    _ = input.began(press(usageA, 0, "a"))
    #expect(try sent.all.last == key(0x00, true, .command))
    #expect(input.row.latches[.command] == .once)
    _ = input.ended(press(usageA, 0, "a"))
    #expect(try Array(sent.all.suffix(2)) == [key(0x00, false, .command), key(KeyCode.leftCommand, false)])
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a hardware ⇧ during Switch Apps steps the switcher back rather than picking an app")
  func hardwareShiftStepsBack() throws {
    let (input, sent) = controlling()
    tap(input, .switchApps)
    let before = sent.all.count
    _ = input.began(press(leftShift, shiftFlag))
    tap(input, .switchApps, at: .seconds(1))
    let both: Modifiers = [.command, .shift]
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        key(KeyCode.leftShift, true, both), key(KeyCode.tab, true, both), key(KeyCode.tab, false, both),
      ]
    )
    #expect(input.keys.isSwitching)
  }

  @Test("with a hardware ⌘ held, Switch Apps only taps Tab, and ⌘ comes up with the hardware key")
  func switchAppsUnderHardwareCommand() throws {
    let (input, sent) = controlling()
    _ = input.began(press(leftCommand, commandFlag))
    tap(input, .switchApps, at: .seconds(1))
    _ = input.ended(press(leftCommand, commandFlag))
    #expect(
      try sent.all == [
        key(KeyCode.leftCommand, true, .command), key(KeyCode.tab, true, .command), key(KeyCode.tab, false, .command),
        key(KeyCode.leftCommand, false),
      ]
    )
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a tap that ends Switch Apps sends the pointer there and ⌘'s up, and no click")
  func clickPicksTheApp() throws {
    let (input, sent) = controlling()
    tap(input, .switchApps)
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
    #expect(try after.last == key(KeyCode.leftCommand, false))
    #expect(input.row.latches[.command] == .off)
  }

  @Test("a key typed after Switch Apps goes after ⌘'s up, so q types q rather than quitting the app picked")
  func keyAfterSwitchApps() throws {
    let (input, sent) = controlling()
    tap(input, .switchApps)
    _ = input.began(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    #expect(try Array(sent.all.suffix(2)) == [key(KeyCode.leftCommand, false), key(KeyCode.q, true)])
  }

  @Test("a click uses a modifier held once up at its up, and a scroll at its end")
  func clickAndScrollUseOnce() throws {
    let (input, sent) = controlling()
    tap(input, .command)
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
    #expect(try sent.all.last == key(KeyCode.leftCommand, false))
    tap(input, .shift, at: .seconds(2))
    input.scroll(CGPoint(x: 0, y: 5), phase: .began)
    input.scroll(CGPoint(x: 0, y: 5), phase: .changed)
    #expect(input.row.latches[.shift] == .once)
    input.scroll(.zero, phase: .ended)
    #expect(try sent.all.last == key(KeyCode.leftShift, false))
  }

  @Test("a held row key repeats on the stage's clock, and stops as its press is cancelled")
  func repeatsUntilCancelled() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    input.row(.press(.down), at: .zero)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    input.row(.cancel(.down), at: .seconds(1))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(try sent.all == [key(KeyCode.down, true), key(KeyCode.down, true), key(KeyCode.down, false)])
  }

  @Test("a let go clears every latch and Switch Apps, and stops a row key repeating")
  func letGoClears() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    tap(input, .control)
    tap(input, .switchApps)
    input.row(.press(.pageDown), at: .seconds(1))
    await eventually { clock.sleeping == 1 }
    input.cover(true)
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(input.row.latches.values.allSatisfy { $0 == .off })
    await eventually { clock.sleeping == 0 }
    input.cover(false)
    let before = sent.all.count
    tap(input, .escape, at: .seconds(2))
    #expect(try Array(sent.all.dropFirst(before)) == [key(KeyCode.escape, true), key(KeyCode.escape, false)])
  }

  @Test("hiding the row lets up every row key still down, its latches too")
  func hidingLetsUp() throws {
    let (input, sent) = controlling()
    tap(input, .command)
    input.row(.press(.left), at: .seconds(1))
    input.rowHidden()
    #expect(try Array(sent.all.suffix(2)) == [key(KeyCode.left, false, .command), key(KeyCode.leftCommand, false)])
    #expect(input.row.latches[.command] == .off)
  }

  @Test("More opens its tray and closes it, and a touch on the picture closes it too")
  func tray() {
    let (input, _) = controlling()
    input.toggleTray()
    #expect(input.row.trayOpen)
    input.toggleTray()
    #expect(!input.row.trayOpen)
    input.toggleTray()
    input.press(0, at: inside, in: picture, time: .zero, by: .touch, reach: ClickCount.pointerReach)
    #expect(!input.row.trayOpen)
  }

  @Test("a held esc goes once")
  func heldEscGoesOnce() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    input.row(.press(.escape), at: .zero)
    #expect(clock.sleeping == 0)
    clock.advance(by: .seconds(5))
    input.row(.lift(.escape), at: .seconds(5))
    #expect(try sent.all == [key(KeyCode.escape, true), key(KeyCode.escape, false)])
  }

  @Test("a held arrow repeats")
  func heldArrowRepeats() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    input.row(.press(.left), at: .zero)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    input.row(.lift(.left), at: .seconds(1))
    #expect(try sent.all == [key(KeyCode.left, true), key(KeyCode.left, true), key(KeyCode.left, false)])
    #expect(input.beat.count == 2)
  }

  @Test("a flick while another key repeats stops that repeat")
  func flickStopsRepeat() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    input.row(.press(.forwardDelete), at: .zero)
    await eventually { clock.sleeping == 1 }
    input.row(.press(.arrows), at: .milliseconds(100))
    input.row(.slide(CGSize(width: 20, height: 0)), at: .milliseconds(150))
    input.row(.lift(.arrows), at: .milliseconds(200))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    let right = [try key(KeyCode.right, true), try key(KeyCode.right, false)]
    #expect(try sent.all == [key(KeyCode.forwardDelete, true)] + right)
  }

  @Test("nothing on the row goes while watching")
  func watching() {
    let (input, sent) = controlling()
    input.draw(.studio(.watching))
    let before = sent.all.count
    tap(input, .escape)
    input.row(.press(.down), at: .zero)
    #expect(sent.all.count == before)
  }
}
