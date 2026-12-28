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
    input.keyChanged(true, for: input)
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
    input.show(.controlling)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.draw(.studio(.watching))
    #expect(sent.all.last == .letGo(LetGo()))
    #expect(sent.all.filter { $0 == .letGo(LetGo()) }.count == 1)
    #expect(stopped.all.count == 1)
    input.release(Click.primary, at: inside, in: picture)
    #expect(sent.all.last == .letGo(LetGo()))
  }

  @Test("over a paused picture a key with ⌘ goes nowhere while Control is chosen, and on to the system while watching")
  func commandOverPause() {
    let (input, _) = made()
    let back = KeyPress.test(0x2F, 1 << 20, "[")
    input.show(.controlling)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    #expect(!input.began(back))
    _ = input.ended(back)
    input.draw(.studio(.watching) { .reconnecting($0) })
    #expect(input.began(back))
  }

  @Test("⌘V and a click ask for control only while watching: over a pause with Control chosen they go nowhere")
  func asksOnlyWhileWatching() {
    let (input, _) = made()
    let asked = Recorder<String>()
    var events = StageEvents.none
    events.watchingPaste = { asked.record("paste") }
    events.watchingInput = { asked.record("click") }
    input.events = events
    input.show(.controlling)
    let paste = KeyPress.test(0x19, 1 << 20, "v")
    let paused = ViewerChromeState.studio(.controlling) { .reconnecting($0) }
    for (chrome, expected) in [(paused, []), (.studio(.watching), ["paste", "click"])] {
      input.draw(chrome)
      #expect(input.began(paste) == (chrome.chosen == .watching))
      _ = input.ended(paste)
      input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
      #expect(asked.all == expected)
    }
  }

  @Test("a click while watching bounces Control rather than reaching the Mac")
  func clickWhileWatching() {
    let (input, sent) = made()
    let watched = Recorder<Int>()
    var events = StageEvents.none
    events.watchingInput = { watched.record(watched.all.count) }
    input.events = events
    input.show(.watching)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    #expect(watched.all.count == 1)
    #expect(sent.all.isEmpty)
  }

  @Test("while watching, a key that writes bounces Control, and a shortcut, Tab or ⌦ does not; all go on to the system")
  func keyWhileWatching() {
    let (input, sent) = made()
    let asked = Recorder<String>()
    var events = StageEvents.none
    events.watchingInput = { asked.record("bounce") }
    input.events = events
    input.show(.watching)
    for press in [KeyPress.test(0x04, 0, "a"), .test(0x04, 1 << 20, "a"), .test(0x2B, 0, "\t"), .test(0x4C)] {
      #expect(input.began(press))
      _ = input.ended(press)
      #expect(asked.all.count == 1)
    }
    #expect(sent.all.isEmpty)
  }

  @Test("a click while watching a Mac that lets this device only watch bounces nothing")
  func clickWhereOnlyWatching() {
    let (input, _) = made()
    let asked = Recorder<String>()
    var events = StageEvents.none
    events.watchingInput = { asked.record("bounce") }
    input.events = events
    var chrome = ViewerChromeState.studio(.watching)
    chrome.canControl = false
    input.draw(chrome)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .touch, reach: ClickCount.pointerReach)
    #expect(asked.all.isEmpty)
  }

  @Test("a button held as the map or VoiceOver moves the view comes up at once, so bringing the pointer drags nothing")
  func viewMoveLetsButtonsUp() throws {
    let (input, sent) = made()
    input.show(.controlling)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.viewMoved(in: picture)
    let up = sent.all.last
    guard case .click(let click) = up else {
      Issue.record("no button came up")
      return
    }
    #expect(!click.down)
    let before = sent.all.count
    input.pointerGlided(to: CGPoint(x: 50, y: 50), in: picture)
    guard case .pointer(let moved) = sent.all.last else {
      Issue.record("the pointer didn't move")
      return
    }
    #expect(moved.buttons.isEmpty)
    input.release(Click.primary, at: inside, in: picture)
    #expect(sent.all.count == before + 1)
  }

  @Test("a press outside the picture sends no down, so its release sends no up")
  func pressOutsideHasNoUp() {
    let (input, sent) = made()
    input.show(.controlling)
    let outside = CGPoint(x: 50, y: 140)
    input.press(Click.primary, at: outside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    let before = sent.all.count
    input.release(Click.primary, at: outside, in: picture)
    #expect(sent.all.count == before)
  }

  @Test("a click pressed while watching and let go once control began sends the Mac nothing, as its press never went")
  func clickAcrossTakeover() {
    let (input, sent) = made()
    input.show(.watching)
    input.press(Click.primary, at: inside, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.show(.controlling)
    let before = sent.all.count
    input.release(Click.primary, at: inside, in: picture)
    #expect(sent.all.count == before)
  }

  @Test("the stage takes the keys while a Mac it could control shows, watching too, but not while something covers it")
  func takesKeys() {
    let (input, _) = made()
    let taking = Recorder<Bool>()
    input.follow(for: taking, StageFollower(keysChanged: { taking.record(input.takesKeys) }))
    input.show(.watching)
    #expect(input.takesKeys)
    input.cover(true)
    #expect(!input.takesKeys)
    #expect(taking.all == [true, false])
  }

  @Test("a modifier let go while something covered the picture doesn't go down on the Mac as control begins")
  func coverForgetsHeld() throws {
    let (input, sent) = made()
    input.show(.watching)
    _ = input.began(.test(leftCommand, command))
    input.cover(true)
    input.cover(false)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  @Test("losing the window forgets the modifier keys held, so none goes down on the Mac as control begins")
  func keyLossForgetsHeld() throws {
    let (input, sent) = made()
    input.show(.watching)
    _ = input.began(.test(leftCommand, command))
    input.keyChanged(false, for: input)
    input.keyChanged(true, for: input)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  @Test("the scene leaving active forgets the modifier keys held, so none goes down on the Mac as control begins")
  func activeLossForgetsHeld() throws {
    let (input, sent) = made()
    input.show(.watching)
    _ = input.began(.test(leftCommand, command))
    input.activeChanged(false)
    input.activeChanged(true)
    input.draw(.studio(.controlling))
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  @Test("the control shortcut typed on the stage takes control, as the stage's events tell")
  func shortcutToggles() {
    let (input, _) = made()
    let toggles = Recorder<Int>()
    var events = StageEvents.none
    events.toggle = { toggles.record(toggles.all.count) }
    input.events = events
    input.show(.watching)
    #expect(!input.began(.test(0x35, 1 << 18 | command, "`")))
    #expect(toggles.all.count == 1)
  }

  @Test("a wheel's turning moves the Mac's pointer to where it begins before its first step, and its steps only scroll")
  func wheelMovesFirst() throws {
    let (input, sent) = StageInput.controlling()
    input.wheel(.zero, at: inside, begins: true, in: picture)
    input.wheel(CGPoint(x: 0, y: -12), at: inside, begins: false, in: picture)
    let (x, y) = StagePointer.position(inside, in: picture)
    let step = Scroll(dx: 0, dy: Scroll.units(-12), lines: false, phase: .none, momentum: .none)
    #expect(sent.all == [.pointer(try #require(Pointer(x: x, y: y, buttons: []))), .scroll(step)])
  }

  @Test("a trackpad's scroll begun with ⌃ held sends one Mission Control and nothing else, ending a coast first")
  func keySwipe() throws {
    let (input, sent) = StageInput.controlling()
    input.scroll(CGPoint(x: 0, y: -40), phase: .began, at: inside, in: picture)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    #expect(input.lift(CGPoint(x: 0, y: -2_000), at: .zero))
    _ = input.coast(at: .milliseconds(20))
    let before = sent.all.count
    input.scroll(CGPoint(x: 0, y: -30), phase: .began, at: inside, in: picture, holding: .control)
    input.scroll(CGPoint(x: 0, y: -40), phase: .changed, at: inside, in: picture)
    input.scroll(CGPoint(x: 0, y: -90), phase: .changed, at: inside, in: picture)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    #expect(!input.lift(CGPoint(x: 0, y: -2_000), at: .seconds(1)))
    let coastEnds = Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)
    let missionControl = InputMessage.systemAction(SystemActionRequest(.missionControl))
    #expect(Array(sent.all.dropFirst(before)) == [.scroll(coastEnds), missionControl])
    #expect(!input.isCoasting)
  }

  @Test("a scroll begun without the key stays a scroll as the key goes down, every movement going, and Off scrolls")
  func keySwipeOnlyAsBegun() throws {
    let (input, sent) = StageInput.controlling()
    input.scroll(CGPoint(x: 0, y: -30), phase: .began, at: inside, in: picture)
    input.scroll(CGPoint(x: 0, y: -90), phase: .changed, at: inside, in: picture, holding: .control)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    let (x, y) = StagePointer.position(inside, in: picture)
    let move = InputMessage.pointer(try #require(Pointer(x: x, y: y, buttons: [])))
    let scrolls = [(-30, ScrollPhase.began), (-90, .changed), (0, .ended)]
      .map { InputMessage.scroll(Scroll(dx: 0, dy: Scroll.units($0.0), lines: false, phase: $0.1, momentum: .none)) }
    #expect(sent.all == [move] + scrolls)
    let (off, offSent) = StageInput.kept(choice: KeyboardChoice(swipeKey: .off))
    off.show(.controlling)
    off.scroll(CGPoint(x: 0, y: -30), phase: .began, at: inside, in: picture, holding: .control)
    #expect(offSent.all == [move, scrolls[0]])
  }

  @Test("a scroll with ⌃ held while ⇧ is latched on the keys row is a ⌃⇧ scroll, not a swipe")
  func keySwipeWithLatch() {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.shift)
    input.scroll(CGPoint(x: 0, y: -90), phase: .began, at: inside, in: picture, holding: .control)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    #expect(!sent.all.contains { if case .systemAction = $0 { true } else { false } })
    #expect(sent.all.contains { if case .scroll = $0 { true } else { false } })
  }

  @Test("a scroll, a swipe or a wheel's step off the picture, over the room a zoom leaves, sends nothing")
  func offPictureSendsNothing() {
    let (input, sent) = StageInput.controlling()
    let below = CGPoint(x: 10, y: 160)
    input.scroll(CGPoint(x: 0, y: -30), phase: .began, at: below, in: picture)
    input.scroll(CGPoint(x: 0, y: -30), phase: .changed, at: inside, in: picture)
    input.scroll(.zero, phase: .ended, at: inside, in: picture)
    #expect(!input.lift(CGPoint(x: 0, y: -2_000), at: .zero))
    input.scroll(CGPoint(x: 0, y: -90), phase: .began, at: below, in: picture, holding: .control)
    input.scroll(.zero, phase: .ended, at: below, in: picture)
    input.wheel(CGPoint(x: 0, y: -12), at: below, begins: true, in: picture)
    #expect(sent.all.isEmpty)
  }

  @Test("⌃⌘K while controlling opens the palette, and keys typed while it covers the picture post nothing to the Mac")
  func paletteTakesTheKeys() {
    let (input, sent) = made()
    let opened = Recorder<Int>()
    var events = StageEvents.none
    events.palette = { opened.record(opened.all.count) }
    input.events = events
    input.show(.controlling)
    #expect(!input.began(.test(0x0E, 1 << 18 | command, "k")))
    #expect(opened.all.count == 1)
    input.cover(true)
    let before = sent.all.count
    _ = input.began(.test(0x04, 0, "a"))
    _ = input.ended(.test(0x04, 0, "a"))
    input.type("send")
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    #expect(sent.all.count == before)
  }

  @Test("a modifier pressed while something covers the picture never goes down on the Mac once it is uncovered")
  func coveredModifierStaysHere() throws {
    let (input, sent) = made()
    input.show(.controlling)
    input.cover(true)
    _ = input.began(.test(leftCommand, command))
    input.cover(false)
    #expect(input.controlling)
    #expect(try !sent.all.contains(commandDown()))
  }

  // ⌘'s press as UIKit gives it: the left ⌘ key's HID usage, with the ⌘ flag.
  private let leftCommand = 0xE3
  private let command = 1 << 20

  private func commandDown() throws -> InputMessage {
    .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command)))
  }

  // Input over a visit whose messages are kept, with ⌃⌘` as the control shortcut.
  private func made() -> (StageInput, Recorder<InputMessage>) {
    let grave = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    return StageInput.kept(choice: KeyboardChoice(shortcut: grave))
  }
}
