import Testing

@testable import EchoMobile

struct SwitchHintTests {
  private let down = Duration.seconds(9)
  private let resigned = Duration.seconds(10)

  private func hint(up: Duration?, otherKey: Bool = false, shown: Int = 0) -> SwitchHint? {
    SwitchHint.after(commandDown: down, commandUp: up, resigned: resigned, otherKey: otherKey, shown: shown)
  }

  @Test("⌘ let go 12 ms before the scene resigned shows the switch line")
  func letGoJustBefore() {
    #expect(hint(up: resigned - .milliseconds(12)) == .appSwitcher)
    #expect(hint(up: resigned - .milliseconds(50)) == .appSwitcher)
  }

  @Test("⌘ cancelled just after the scene resigned shows the switch line")
  func cancelledJustAfter() {
    #expect(hint(up: resigned + .milliseconds(16)) == .appSwitcher)
    #expect(hint(up: resigned + .milliseconds(50)) == .appSwitcher)
  }

  @Test("⌘ still held 50 ms after the scene resigned shows the Spotlight line")
  func stillHeld() {
    #expect(hint(up: nil) == .spotlight)
    #expect(hint(up: resigned + .milliseconds(51)) == .spotlight)
    #expect(hint(up: resigned + .milliseconds(600)) == .spotlight)
  }

  @Test("⌘ let go 80 ms before the scene resigned shows nothing, nor ⌘ that went down after it")
  func tooEarly() {
    #expect(hint(up: resigned - .milliseconds(80)) == nil)
    let late = SwitchHint.after(
      commandDown: resigned + .milliseconds(10),
      commandUp: nil,
      resigned: resigned,
      otherKey: false,
      shown: 0
    )
    #expect(late == nil)
  }

  @Test("⌘ held with another key shows nothing")
  func withAnotherKey() {
    #expect(hint(up: resigned - .milliseconds(12), otherKey: true) == nil)
    #expect(hint(up: nil, otherKey: true) == nil)
  }

  @Test("it shows at most twice, ever")
  func atMostTwice() {
    #expect(hint(up: nil, shown: 1) == .spotlight)
    #expect(hint(up: nil, shown: 2) == nil)
    #expect(hint(up: resigned - .milliseconds(12), shown: 2) == nil)
  }

  @MainActor
  @Test("the line's keys are ⌥ ⇥ for the app switcher and ⌥ Space for Spotlight, and it names the Mac")
  func keysAndWords() {
    #expect(SwitchHint.appSwitcher.keys == "⌥ ⇥")
    #expect(SwitchHint.spotlight.keys == "⌥ Space")
    #expect(SwitchHint.appSwitcher.words(on: "Studio") == "switches apps on Studio")
    #expect(SwitchHint.spotlight.words(on: "Studio") == "opens Spotlight on Studio")
  }
}
