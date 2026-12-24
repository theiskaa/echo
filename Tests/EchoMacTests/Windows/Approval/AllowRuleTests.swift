import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct AllowRuleTests {
  @Test("a request with a code to compare is the prompt's, and one that scanned this Mac's code is the sheet's")
  func whereAnswered() {
    let compared = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    let scanned = PairingRequest(scanned: "iPhone", device: .iPhone)
    #expect(AllowRule.prompted(compared) == compared)
    #expect(AllowRule.prompted(scanned) == nil)
    #expect(AllowRule.prompted(nil) == nil)
    #expect(AllowRule.scanned(scanned) == scanned)
    #expect(AllowRule.scanned(compared) == nil)
    #expect(AllowRule.scanned(nil) == nil)
  }

  @Test("Allow doesn't count in a request's first 700 ms, nor for another request's code")
  func allowCounts() {
    #expect(!AllowRule.counts(id: "599397", shown: "599397", upFor: .milliseconds(699)))
    #expect(AllowRule.counts(id: "599397", shown: "599397", upFor: .milliseconds(700)))
    #expect(!AllowRule.counts(id: "599397", shown: "123456", upFor: .seconds(5)))
    #expect(!AllowRule.counts(id: "599397", shown: nil, upFor: .seconds(5)))
    #expect(!AllowRule.settled(.milliseconds(699)))
    #expect(AllowRule.settled(.milliseconds(700)))
  }

  @Test("Allow lets a Mac in at once only when the person pressed it and made every choice themselves")
  func confirms() {
    #expect(!AllowRule.confirms(.person, choicesByPerson: true))
    #expect(AllowRule.confirms(.elsewhere, choicesByPerson: true))
    #expect(AllowRule.confirms(.person, choicesByPerson: false))
  }

  @Test("a confirmed Allow counts only while the same request asks, with the choices it was confirmed for")
  func confirmedCounts() {
    let asked = PromptChoice(control: false, remember: false)
    #expect(AllowRule.counts(id: "599397", asking: "599397", choice: asked, confirmedFor: asked))
    #expect(!AllowRule.counts(id: "599397", asking: nil, choice: asked, confirmedFor: asked))
    #expect(!AllowRule.counts(id: "599397", asking: "123456", choice: asked, confirmedFor: asked))
    let changed = PromptChoice(control: false, remember: true)
    #expect(!AllowRule.counts(id: "599397", asking: "599397", choice: changed, confirmedFor: asked))
  }

  @Test("a confirmed Allow lets nothing in once Unlock was chosen after the owner was asked")
  func confirmedWithoutUnlock() {
    let asked = PromptChoice()
    var unlocking = asked
    unlocking.unlock = true
    #expect(!AllowRule.counts(id: "599397", asking: "599397", choice: unlocking, confirmedFor: asked))
  }

  @Test("a request that went in its last second unanswered ran out; one answered here or withdrawn earlier didn't")
  func ranOut() {
    #expect(AllowRule.ranOut(upFor: .seconds(59), answered: false))
    #expect(AllowRule.ranOut(upFor: .seconds(61), answered: false))
    #expect(!AllowRule.ranOut(upFor: .seconds(60), answered: true))
    #expect(!AllowRule.ranOut(upFor: .milliseconds(58_900), answered: false))
  }

  @Test("the time left counts down a minute from where it began, below zero once it ran out, and none before it began")
  func left() {
    let received = Date(timeIntervalSinceReferenceDate: 1_000)
    let now = received.addingTimeInterval(8.5)
    #expect(AllowRule.elapsed(since: received, now: now) == .milliseconds(8_500))
    #expect(AllowRule.elapsed(since: nil, now: now) == .zero)
    #expect(AllowRule.left(after: .milliseconds(8_500)) == .milliseconds(51_500))
    #expect(AllowRule.left(after: .zero) == Admission.decisionWindow)
    #expect(AllowRule.left(after: .seconds(63)) == .seconds(-3))
  }
}
