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

  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }

  // A tap on a key of the row, its lift a tenth of a second after it lands.
  private func tap(_ input: StageInput, _ key: KeyRowKey, at time: Duration = .zero) {
    input.rowPress(key, at: time)
    input.rowLift(key, at: time + .milliseconds(100))
  }

  // Input over a visit Studio lets this device control, whose messages are kept, with `text` copied here.
  private func controlling(clock: ManualClock = ManualClock(), copied text: String? = nil)
    -> (StageInput, Recorder<InputMessage>)
  {
    let pasteboard = Pasteboard(changeCount: { 1 }, isPrivate: { false }, text: { text }, put: { _ in })
    let clipboard = MobileClipboard(pasteboard)
    let input = StageInput(clipboard: clipboard, shortcut: { .mobileStandard }, remaps: { true }, clock: clock)
    let sent = Recorder<InputMessage>()
    input.begin(ViewerInput(clipboard: clipboard.reader(), send: { sent.record($0) }))
    input.draw(.studio(.controlling))
    input.keyChanged(true)
    input.activeChanged(true)
    return (input, sent)
  }

  @Test("the row's Paste sends what the system's button read, then ⌘V with the latched modifiers, then V's up")
  func paste() async throws {
    let (input, sent) = controlling()
    tap(input, .option)
    input.rowPaste("hello")
    await eventually { sent.all.count == 5 }
    let text = try #require(ClipboardText("hello"))
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, true, .option), .clipboard(text), key(KeyCode.v, true, [.command, .option]),
        key(KeyCode.v, false, .option), key(KeyCode.leftOption, false),
      ]
    )
    #expect(input.latches[.option] == .off)
  }

  @Test("a tap that ends Switch Apps sends the pointer there and ⌘'s up, and no click")
  func clickPicksTheApp() throws {
    let (input, sent) = controlling()
    tap(input, .switchApps)
    let before = sent.all.count
    input.press(Click.primary, at: inside, in: picture, time: .seconds(1))
    input.release(Click.primary, at: inside, in: picture)
    let after = Array(sent.all.dropFirst(before))
    #expect(after.count == 2)
    #expect(after.first.map { if case .pointer = $0 { true } else { false } } == true)
    #expect(try after.last == key(KeyCode.leftCommand, false))
    #expect(input.latches[.command] == .off)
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
    input.press(Click.primary, at: inside, in: picture, time: .seconds(1))
    #expect(input.latches[.command] == .once)
    input.release(Click.primary, at: inside, in: picture)
    #expect(try sent.all.last == key(KeyCode.leftCommand, false))
    tap(input, .shift, at: .seconds(2))
    input.scroll(CGPoint(x: 0, y: 5), phase: .began)
    input.scroll(CGPoint(x: 0, y: 5), phase: .changed)
    #expect(input.latches[.shift] == .once)
    input.scroll(.zero, phase: .ended)
    #expect(try sent.all.last == key(KeyCode.leftShift, false))
  }

  @Test("a held row key repeats on the stage's clock, and stops as its press is cancelled")
  func repeatsUntilCancelled() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    input.rowPress(.down, at: .zero)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeat.delay)
    await eventually { sent.all.count == 2 }
    input.rowLift(.down, at: .seconds(1))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeat.delay)
    #expect(try sent.all == [key(KeyCode.down, true), key(KeyCode.down, true), key(KeyCode.down, false)])
  }

  @Test("a let go clears every latch and Switch Apps, and stops a row key repeating")
  func letGoClears() async throws {
    let clock = ManualClock()
    let (input, sent) = controlling(clock: clock)
    tap(input, .control)
    tap(input, .switchApps)
    input.rowPress(.pageDown, at: .seconds(1))
    await eventually { clock.sleeping == 1 }
    input.cover(true)
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(input.latches.values.allSatisfy { $0 == .off })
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
    input.rowPress(.left, at: .seconds(1))
    input.rowHidden()
    #expect(try Array(sent.all.suffix(2)) == [key(KeyCode.left, false, .command), key(KeyCode.leftCommand, false)])
    #expect(input.latches[.command] == .off)
  }

  @Test("More turns the page, back to the first after the last, and a key still down comes up as it does")
  func more() throws {
    let (input, sent) = controlling()
    input.fitted(3)
    input.rowPress(.tab, at: .zero)
    input.rowPress(.more, at: .zero)
    #expect(input.page == 1)
    #expect(try sent.all.last == key(KeyCode.tab, false))
    input.rowActivate(.more)
    input.rowActivate(.more)
    #expect(input.page == 0)
  }

  @Test("nothing on the row goes while watching")
  func watching() {
    let (input, sent) = controlling()
    input.draw(.studio(.watching))
    let before = sent.all.count
    tap(input, .escape)
    tap(input, .command)
    #expect(sent.all.count == before)
    #expect(input.latches[.command] != .once)
  }
}
