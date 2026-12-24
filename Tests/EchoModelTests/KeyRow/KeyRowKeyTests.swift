import Testing

@testable import EchoModel

struct KeyRowKeyTests {
  @Test("a slide off takes back only what waits for the lift, and never ⌘'s slide to its open panel")
  func takesBack() {
    let lifts: [KeyRowKey] = [.paste, .palette, .customize, .control, .option, .shift, .command]
    #expect(lifts.allSatisfy { $0.takesBack(panel: false) })
    #expect(!KeyRowKey.command.takesBack(panel: true))
    let lands: [KeyRowKey] = [.escape, .delete, .arrows, .switchApps, .more, .macCommand(.undo)]
    #expect(lands.allSatisfy { !$0.takesBack(panel: false) })
  }
}
