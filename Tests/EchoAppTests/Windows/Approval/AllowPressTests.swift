import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

/// The press on Allow, on the clock it is given. Only presses the person made themselves are tried, so macOS never
/// asks to confirm the owner.
@MainActor
struct AllowPressTests {
  private let clock = ManualClock()
  private let press: AllowPress
  private let first = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
  private let second = PairingRequest(scanned: "Maya’s iPhone", device: .iPhone)

  init() {
    press = AllowPress(echo: .keyless(Preferences(PreferenceStore.inMemory())), elapsed: clock.elapsed())
  }

  @Test("Allow counts from 700 ms after its request showed, on the given clock")
  func settles() {
    press.shows(first)
    clock.advance(by: .milliseconds(699))
    press.allow(first, from: .person)
    #expect(!press.allowed)
    #expect(press.upFor(first) == .milliseconds(699))
    clock.advance(by: .milliseconds(1))
    press.allow(first, from: .person)
    #expect(press.allowed)
    #expect(press.answered)
  }

  @Test("a request that replaced another is seen anew: its time starts again and it inherits no answer")
  func replaced() {
    press.shows(first)
    clock.advance(by: .seconds(5))
    press.allow(first, from: .person)
    #expect(press.allowed)
    #expect(!press.shows(first))
    #expect(press.shows(second))
    #expect(!press.answered)
    #expect(!press.allowed)
    #expect(press.upFor == .zero)
    #expect(press.upFor(first) == .zero)
    clock.advance(by: .milliseconds(699))
    press.allow(second, from: .person)
    #expect(!press.allowed)
  }

  @Test("an answer for the request that was replaced lets nothing in, however long the new one has been up")
  func answerAfterReplacement() {
    press.shows(first)
    clock.advance(by: .seconds(2))
    press.shows(second)
    clock.advance(by: .seconds(2))
    press.allow(first, from: .person)
    #expect(!press.allowed)
    #expect(!press.answered)
    press.deny(second)
    #expect(press.answered)
    #expect(!press.allowed)
  }

  @Test("a withdrawn request answered by nobody ran out only if it was up to its last second")
  func withdrawn() {
    press.shows(first)
    clock.advance(by: .milliseconds(58_999))
    #expect(!AllowRule.ranOut(upFor: press.upFor, answered: press.answered))
    clock.advance(by: .milliseconds(1))
    #expect(AllowRule.ranOut(upFor: press.upFor, answered: press.answered))
  }

  @Test("the sheet counts its time left from when it showed the device, the prompt from when this Mac received it")
  func countdownBaselines() {
    clock.advance(by: .seconds(3))
    press.shows(second)
    clock.advance(by: .seconds(2))
    #expect(AllowRule.left(after: press.upFor(second)) == .seconds(58))
    let received = Date(timeIntervalSinceReferenceDate: 0)
    let elapsed = AllowRule.elapsed(since: received, now: received.addingTimeInterval(5))
    #expect(AllowRule.left(after: elapsed) == .seconds(55))
  }
}
