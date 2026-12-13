import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputCommandsTests {
  // A player that keeps what it plays.
  private final class Played {
    var haptics: [Haptic] = []
  }

  private func felt(_ input: StageInput) -> Played {
    let played = Played()
    input.haptics.player = HapticPlayer(prepare: { _ in }, play: { haptic, _ in played.haptics.append(haptic) })
    input.haptics.allowed = { true }
    return played
  }

  // ⌘'s ups sent so far.
  private func commandUps(_ sent: Recorder<InputMessage>) throws -> Int {
    let up = try InputMessage.key(KeyCode.leftCommand, false)
    return sent.all.filter { $0 == up }
      .count
  }

  @Test("⌘ held still on the row for half a second opens the panel over the pad, and ⌘ comes up as it opens")
  func panelOpens() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    let played = felt(input)
    input.row(.press(.command), at: .seconds(1))
    input.row(.moved(.command, CGPoint(x: 10, y: 10)), at: .seconds(1))
    #expect(try sent.all.last == .key(KeyCode.leftCommand, true, .command))
    await eventually { clock.sleeping > 0 }
    clock.advance(by: .milliseconds(499))
    #expect(input.row.commands == nil)
    clock.advance(by: .milliseconds(1))
    await eventually { input.row.commands != nil }
    #expect(input.row.commands == CommandPanel.standard)
    #expect(try sent.all.last == .key(KeyCode.leftCommand, false))
    #expect(played.haptics.contains(.light))
  }

  @Test("a finger landing on the stage before the panel opens keeps ⌘ held for a ⌘-click, and no panel opens")
  func stageFirst() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.command), at: .zero)
    await eventually { clock.sleeping > 0 }
    input.fingerLanded(at: .milliseconds(200))
    clock.advance(by: .seconds(1))
    await eventually { clock.sleeping == 0 }
    #expect(input.row.commands == nil)
    #expect(try commandUps(sent) == 0)
    #expect(input.keys.rowModifiers == .command)
  }

  @Test("a command tapped on the panel goes as ⌘ with its letter typed, which the Mac's layout makes its key")
  func tapped() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.showCommands, at: .zero)
    #expect(input.row.commands != nil)
    input.row(.command(.undo), at: .seconds(1))
    let z = try #require(TypedText("z"))
    #expect(
      try Array(sent.all.suffix(3)) == [
        .key(KeyCode.leftCommand, true, .command), .text(z), .key(KeyCode.leftCommand, false),
      ]
    )
    #expect(input.row.commands == nil)
  }

  @Test("⌘ held still and slid onto a command goes as it lifts")
  func slidAndLifted() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.command), at: .zero)
    input.row(.moved(.command, CGPoint(x: 10, y: 10)), at: .zero)
    await eventually { clock.sleeping > 0 }
    clock.advance(by: CommandPanel.hold)
    await eventually { input.row.commands != nil }
    input.row(.commandsLaidOut([.copy: CGRect(x: 0, y: -100, width: 90, height: 70)]), at: .seconds(1))
    input.row(.moved(.command, CGPoint(x: 40, y: -60)), at: .seconds(1))
    input.row(.lift(.command), at: .seconds(1))
    input.row(.cancel(.command), at: .seconds(1))
    let c = try #require(TypedText("c"))
    #expect(sent.all.contains(.text(c)))
    #expect(try sent.all.last == .key(KeyCode.leftCommand, false))
    #expect(input.row.commands == nil)
  }

  @Test("q typed on the on-screen keyboard while Switch Apps is held goes as ⌘Q, never as text here")
  func onScreenQuits() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.type("q")
    let q = try #require(TypedText("q"))
    #expect(sent.all.last == .text(q))
    #expect(input.keys.isSwitching)
    #expect(input.keys.rowModifiers == .command)
  }

  @Test("each step of a slide while Switch Apps is held is felt as a picker's tick")
  func stepsFelt() {
    let clock = ManualClock()
    let (input, _) = StageInput.controlling(clock: clock)
    let played = felt(input)
    input.row(.press(.switchApps), at: .zero)
    input.slideSwitcher(by: 40)
    clock.advance(by: .milliseconds(200))
    input.slideSwitcher(by: 40)
    clock.advance(by: .milliseconds(200))
    input.slideSwitcher(by: 10)
    #expect(played.haptics.filter { $0 == .selection }.count == 2)
  }

  @Test("letting go of Switch Apps after a slide switches, ⌘ coming up once")
  func slideAndLift() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.slideSwitcher(by: 40)
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.tab, true, .command), .key(KeyCode.tab, false, .command)])
    input.row(.lift(.switchApps), at: .milliseconds(100))
    input.row(.cancel(.switchApps), at: .milliseconds(100))
    #expect(try commandUps(sent) == 1)
    #expect(!input.keys.isSwitching)
  }

  @Test("the scene going while Switch Apps is held lets ⌘ up once, and the finger's lift after it sends nothing")
  func backgrounded() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.sceneDisconnected()
    #expect(try commandUps(sent) == 1)
    let count = sent.all.count
    input.row(.lift(.switchApps), at: .seconds(1))
    input.row(.cancel(.switchApps), at: .seconds(1))
    input.slideSwitcher(by: 80)
    #expect(sent.all.count == count)
  }

  @Test("control stopping while Switch Apps is held lets everything go, and the finger's lift sends nothing")
  func controlLost() {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.show(.watching)
    #expect(sent.all.last == .letGo(LetGo()))
    let count = sent.all.count
    input.row(.lift(.switchApps), at: .seconds(1))
    #expect(sent.all.count == count)
  }

  @Test("Q from a hardware keyboard while Switch Apps is held goes with ⌘, quitting the app picked, once")
  func hardwareQuits() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    _ = input.began(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    _ = input.ended(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.q, true, .command), .key(KeyCode.q, false, .command)])
    #expect(input.keys.isSwitching)
  }

  @Test("a finger on the pad while Switch Apps is held steps the switcher, never ending it")
  func padTouchKeepsSwitcher() {
    let (input, _) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.fingerLanded(at: .milliseconds(100))
    #expect(input.keys.holdsSwitcher)
    #expect(input.keys.isSwitching)
  }
}
