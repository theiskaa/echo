import EchoUI
import Testing

@testable import EchoMobile

struct ModifierLatchTests {
  // A tap on the key from `time`, lifting a tenth of a second later.
  private func tap(_ latch: inout ModifierLatch, at time: Duration) {
    latch.press(at: time)
    latch.lift(at: time + .milliseconds(100))
  }

  @Test("a tap holds a modifier for the next key, then lets it go")
  func once() {
    var latch = ModifierLatch()
    tap(&latch, at: .zero)
    #expect(latch.latch == .once)
    #expect(latch.isDown)
    latch.use()
    #expect(latch.latch == .off)
    #expect(!latch.isDown)
  }

  @Test("two quick taps lock it until a third")
  func locks() {
    var latch = ModifierLatch()
    tap(&latch, at: .zero)
    tap(&latch, at: .milliseconds(300))
    #expect(latch.latch == .locked)
    latch.use()
    #expect(latch.latch == .locked)
    tap(&latch, at: .seconds(2))
    #expect(latch.latch == .off)
  }

  @Test("a slow second tap lets it go")
  func slowSecondTap() {
    var latch = ModifierLatch()
    tap(&latch, at: .zero)
    tap(&latch, at: .milliseconds(700))
    #expect(latch.latch == .off)
  }

  @Test("holding the key keeps it down until the finger lifts")
  func holding() {
    var latch = ModifierLatch()
    latch.press(at: .zero)
    #expect(latch.latch == .held)
    #expect(latch.isDown)
    latch.lift(at: .seconds(1))
    #expect(!latch.isDown)
  }

  @Test("a touch held past 0.4 s or with another input is a hold and leaves the latch as it was")
  func holdLeavesTheLatch() {
    var latch = ModifierLatch()
    latch.press(at: .zero)
    latch.lift(at: .milliseconds(500))
    #expect(latch.latch == .off)
    tap(&latch, at: .seconds(1))
    latch.press(at: .seconds(2))
    latch.interrupt()
    latch.lift(at: .seconds(2) + .milliseconds(100))
    #expect(latch.latch == .once)
  }

  @Test("a touch that ends with no lift leaves the latch as it was")
  func endedTouch() {
    var latch = ModifierLatch()
    latch.press(at: .zero)
    latch.endTouch()
    #expect(latch.latch == .off)
    #expect(!latch.isDown)
    latch.lift(at: .milliseconds(100))
    #expect(latch.latch == .off)
  }

  @Test("VoiceOver's presses step it from off to once, to locked, to off")
  func steps() {
    var latch = ModifierLatch()
    var seen: [Latch] = []
    for _ in 0..<3 {
      latch.step()
      seen.append(latch.latch)
    }
    #expect(seen == [.once, .locked, .off])
  }
}
