import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputTests {
  private let picture = CGSize(width: 100, height: 100)
  private let inside = CGPoint(x: 10, y: 10)

  @Test("input goes to the Mac only while controlling, with the window key, the scene active and nothing over it")
  func routes() {
    let (input, _) = made()
    input.draw(.studio(.controlling))
    #expect(!input.controlling)
    input.keyChanged(true)
    #expect(!input.controlling)
    input.activeChanged(true)
    #expect(input.controlling)
    input.cover(true)
    #expect(!input.controlling)
  }

  @Test("control stopping lets go of everything once: what the Mac holds, and what the stage's views have under way")
  func letsGoOnce() {
    let (input, sent) = made()
    let stopped = Recorder<Int>()
    input.follow(for: stopped, StageFollower(letGo: { stopped.record(stopped.all.count) }))
    takeControl(input)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick)
    input.draw(.studio(.watching))
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(sent.all.filter { $0 == .letGo(LetGo()) }.count == 1)
    #expect(stopped.all.count == 1)
    input.release(Click.primary, at: inside, in: picture)
    #expect(sent.all.last == .letGo(LetGo()))
  }

  @Test("a click while watching bounces Control rather than reaching the Mac")
  func clickWhileWatching() {
    let (input, sent) = made()
    let watched = Recorder<Int>()
    var events = StageEvents.none
    events.watchingInput = { watched.record(watched.all.count) }
    input.events = events
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick)
    #expect(watched.all.count == 1)
    #expect(sent.all.isEmpty)
  }

  @Test("the stage takes the keys while a Mac it could control shows, watching too, but not while something covers it")
  func takesKeys() {
    let (input, _) = made()
    let taking = Recorder<Bool>()
    input.follow(for: taking, StageFollower(keysChanged: { taking.record($0) }))
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    #expect(input.takesKeys)
    input.cover(true)
    #expect(!input.takesKeys)
    #expect(taking.all == [true, false])
  }

  @Test("a modifier let go while something covered the picture doesn't go down on the Mac as control begins")
  func coverForgetsHeld() throws {
    let (input, sent) = made()
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    _ = input.began(press(leftCommand, command))
    input.cover(true)
    input.cover(false)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  @Test("losing the window forgets the modifier keys held, so none goes down on the Mac as control begins")
  func keyLossForgetsHeld() throws {
    let (input, sent) = made()
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    _ = input.began(press(leftCommand, command))
    input.keyChanged(false)
    input.keyChanged(true)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  @Test("the scene leaving active forgets the modifier keys held, so none goes down on the Mac as control begins")
  func activeLossForgetsHeld() throws {
    let (input, sent) = made()
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    _ = input.began(press(leftCommand, command))
    input.activeChanged(false)
    input.activeChanged(true)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  // ⌘'s press as UIKit gives it: the left ⌘ key's HID usage, with the ⌘ flag.
  private let leftCommand = 0xE3
  private let command = 1 << 20

  private func press(_ usage: Int, _ flags: Int) -> KeyPress {
    KeyPress(usage: usage, flags: flags, characters: "", time: .zero)
  }

  private func commandDown() throws -> InputMessage {
    .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command)))
  }

  // Input over a visit whose messages are kept, with a clipboard that holds nothing.
  private func made() -> (StageInput, Recorder<InputMessage>) {
    let clipboard = MobileClipboard(.empty)
    let grave = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    let input = StageInput(clipboard: clipboard, choice: { KeyboardChoice(shortcut: grave) }, clock: ManualClock())
    let sent = Recorder<InputMessage>()
    input.begin(ViewerInput(clipboard: clipboard.reader(), send: { sent.record($0) }))
    return (input, sent)
  }

  @Test("the control shortcut typed on the stage takes control, as the stage's events tell")
  func shortcutToggles() {
    let (input, _) = made()
    let toggles = Recorder<Int>()
    var events = StageEvents.none
    events.toggle = { toggles.record(toggles.all.count) }
    input.events = events
    input.draw(.studio(.watching))
    input.keyChanged(true)
    input.activeChanged(true)
    #expect(!input.began(KeyPress(usage: 0x35, flags: 1 << 18 | command, characters: "`", time: .zero)))
    #expect(toggles.all.count == 1)
  }

  private func takeControl(_ input: StageInput) {
    input.draw(.studio(.controlling))
    input.keyChanged(true)
    input.activeChanged(true)
  }
}
