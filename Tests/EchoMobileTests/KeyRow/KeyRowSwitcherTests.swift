import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowSwitcherTests {
  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  // Switch Apps pressed at `time`: ⌘ down and the switcher showing.
  private func holding(at time: Duration = .zero) -> KeyRowPresses {
    var row = KeyRowPresses()
    _ = row.press(.switchApps, at: time, held: [])
    return row
  }

  @Test("sliding while Switch Apps is held steps the switcher with Tab, and back with ⇧Tab, ⌘ held all along")
  func steps() throws {
    var row = holding()
    #expect(row.slideSwitcher(by: 20, held: []).isEmpty)
    #expect(try row.slideSwitcher(by: 20, held: []) == [key(48, true, .command), key(48, false, .command)])
    #expect(
      try row.slideSwitcher(by: -40, held: []) == [
        key(56, true, [.command, .shift]), key(48, true, [.command, .shift]), key(48, false, [.command, .shift]),
        key(56, false, .command),
      ]
    )
    #expect(row.switcherSteps == 2)
    #expect(row.modifiers == .command)
  }

  @Test("the lift after a hold switches, ⌘ coming up once, and the touch's end after it sends nothing")
  func holdSwitches() throws {
    var row = holding()
    #expect(try row.lift(.switchApps, at: .milliseconds(600), held: []) == [key(55, false)])
    #expect(row.cancel(.switchApps, held: []).isEmpty)
    #expect(!row.isSwitching)
    #expect(row.modifiers.isEmpty)
  }

  @Test("the lift after a step switches however quick")
  func stepSwitches() throws {
    var row = holding()
    _ = row.slideSwitcher(by: 40, held: [])
    #expect(try row.lift(.switchApps, at: .milliseconds(100), held: []) == [key(55, false)])
  }

  @Test("a quick tap switches once, ⌘ coming up as it lifts, and a slide after it steps nothing")
  func tapSwitchesOnce() throws {
    var row = holding()
    #expect(try row.lift(.switchApps, at: .milliseconds(100), held: []) == [key(55, false)])
    #expect(row.cancel(.switchApps, held: []).isEmpty)
    #expect(!row.isSwitching)
    #expect(row.modifiers.isEmpty)
    #expect(row.slideSwitcher(by: 80, held: []).isEmpty)
  }

  @Test("a touch on Switch Apps the system took switches, ⌘ coming up once")
  func cancelled() throws {
    var row = holding()
    #expect(try row.cancel(.switchApps, held: []) == [key(55, false)])
    #expect(row.cancel(.switchApps, held: []).isEmpty)
    #expect(row.lift(.switchApps, at: .seconds(1), held: []).isEmpty)
  }

  @Test("everything held let go sends ⌘'s up once, and the finger's lift after it nothing")
  func released() throws {
    var row = holding()
    #expect(try row.release(held: []) == [key(55, false)])
    #expect(row.lift(.switchApps, at: .seconds(1), held: []).isEmpty)
    #expect(row.slideSwitcher(by: 80, held: []).isEmpty)
  }

  @Test("control lost forgets the switcher, and the finger's lift sends nothing")
  func controlLost() {
    var row = holding()
    row.letGo()
    #expect(row.lift(.switchApps, at: .seconds(1), held: []).isEmpty)
    #expect(row.cancel(.switchApps, held: []).isEmpty)
    #expect(row.modifiers.isEmpty)
  }

  @Test("a finger landing on the stage while Switch Apps is held leaves ⌘ and the switcher as they are")
  func stageTouch() {
    var row = holding()
    row.stageTouched()
    #expect(row.isSwitching)
    #expect(row.switcher != nil)
  }

  @Test("the switcher shows for a slide or Q only while Switch Apps is held with ⌘ down")
  func shows() {
    let row = holding()
    #expect(row.switcherShows(held: []))
    let idle = KeyRowPresses()
    #expect(!idle.switcherShows(held: .command))
  }

  @Test("Switch Apps held over a ⌘ held once lets ⌘ go with its Tab, so a slide after it sends nothing")
  func commandOnce() throws {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    _ = row.lift(.command, at: .milliseconds(100), held: [])
    #expect(
      try row.press(.switchApps, at: .milliseconds(200), held: []) == [
        key(48, true, .command), key(48, false, .command), key(55, false),
      ]
    )
    #expect(!row.switcherShows(held: []))
    #expect(row.slideSwitcher(by: 80, held: []).isEmpty)
  }

  @Test("with ⇧ locked a slide right still steps on, ⇧ up around its Tab and down again")
  func shiftLocked() throws {
    var row = KeyRowPresses()
    _ = row.press(.shift, at: .zero, held: [])
    _ = row.lift(.shift, at: .milliseconds(100), held: [])
    _ = row.press(.shift, at: .milliseconds(200), held: [])
    _ = row.lift(.shift, at: .milliseconds(300), held: [])
    _ = row.press(.switchApps, at: .seconds(1), held: [])
    #expect(
      try row.slideSwitcher(by: 40, held: []) == [
        key(56, false, .command), key(48, true, .command), key(48, false, .command),
        key(56, true, [.command, .shift]),
      ]
    )
    #expect(
      try row.slideSwitcher(by: -40, held: []) == [
        key(48, true, [.command, .shift]), key(48, false, [.command, .shift]),
      ]
    )
  }

  @Test("another key ends the switcher, ⌘ first, and the finger's lift after it sends nothing")
  func interrupted() throws {
    var row = holding()
    #expect(try row.press(.escape, at: .milliseconds(200), held: []) == [key(55, false), key(53, true)])
    #expect(row.lift(.switchApps, at: .seconds(1), held: []).isEmpty)
  }
}
