import Testing

@testable import EchoModel

struct KeyRowKeyTests {
  @Test("a slide off takes back only what waits for the lift, and never ⌘'s slide to its open panel")
  func takesBack() {
    let lifts: [KeyRowKey] = [
      .paste, .palette, .customize, .windows, .lastWindow, .control, .option, .shift, .command, .macCommand(.undo),
      .missionControl,
    ]
    #expect(lifts.allSatisfy { $0.takesBack(panel: false) })
    #expect(!KeyRowKey.command.takesBack(panel: true))
    let lands: [KeyRowKey] = [.escape, .delete, .arrows, .switchApps, .more, .shortcut("a")]
    #expect(lands.allSatisfy { !$0.takesBack(panel: false) })
  }

  @Test("what does one whole thing waits for the lift, so its name is read first, and a keyboard's key never does")
  func pressesAtLift() {
    let whole: [KeyRowKey] = [.macCommand(.quitApp), .spotlight, .missionControl, .lookUp, .allKeys]
    #expect(whole.allSatisfy { $0.pressesAtLift })
    let real: [KeyRowKey] = [.escape, .returnKey, .function(5), .delete, .command, .switchApps, .shortcut("a")]
    #expect(real.allSatisfy { !$0.pressesAtLift })
  }
}
