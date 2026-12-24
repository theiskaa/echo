import EchoFront
import EchoLink
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct SwitchAskTests {
  private let ask = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
  private let macs = [listed("Office"), listed("Studio")]

  private static func listed(_ name: String, at address: String? = nil) -> ListedMac {
    let address = address ?? name
    return ListedMac(id: address, name: name, address: address, online: true, sharing: true, otherKey: false)
  }

  @Test("the Mac picked is found by its choice wherever it is listed, and not while it isn't")
  func destination() {
    #expect(ask.destination(in: macs) == .mac(macs[1]))
    #expect(ask.destination(in: [Self.listed("Office")]) == nil)
  }

  @Test("Pair… picked leads to the pair page, whatever Macs are listed")
  func pair() {
    let pair = SwitchAsk(picked: .add, visit: 1)
    #expect(pair.destination(in: []) == .pair)
  }

  @Test("the question shows over its own visit once it let this Mac in, before its first picture too, until it ends")
  func prompting() {
    #expect(ask.prompting(over: VisitShown.office(), in: macs) == .mac(macs[1]))
    #expect(ask.prompting(over: VisitShown.office(onStage: false), in: macs) == .mac(macs[1]))
    #expect(ask.prompting(over: VisitShown.office(letIn: false, onStage: false), in: macs) == nil)
    #expect(ask.prompting(over: VisitShown.office(ended: true, onStage: false), in: macs) == nil)
    #expect(ask.prompting(over: VisitShown.office(serial: 2), in: macs) == nil)
    #expect(ask.prompting(over: nil, in: macs) == nil)
    #expect(ask.prompting(over: VisitShown.office(), in: [Self.listed("Office")]) == nil)
  }

  @Test("Switch opens the Mac picked over its own visit however that visit stands, and nothing over another")
  func confirming() {
    #expect(ask.confirming(over: VisitShown.office(), in: macs) == .mac(macs[1]))
    #expect(ask.confirming(over: VisitShown.office(letIn: false, onStage: false), in: macs) == .mac(macs[1]))
    #expect(ask.confirming(over: VisitShown.office(ended: true, onStage: false), in: macs) == .mac(macs[1]))
    #expect(ask.confirming(over: VisitShown.office(serial: 2), in: macs) == nil)
    #expect(ask.confirming(over: nil, in: macs) == nil)
    #expect(ask.confirming(over: VisitShown.office(), in: [Self.listed("Office")]) == nil)
  }

  @Test("the question waits only while its own visit's picture has the card and the visit hasn't ended")
  func stays() {
    #expect(ask.stays(with: VisitShown.office()))
    #expect(!ask.stays(with: VisitShown.office(onStage: false)))
    #expect(!ask.stays(with: VisitShown.office(ended: true)))
    #expect(!ask.stays(with: VisitShown.office(serial: 2)))
    #expect(!ask.stays(with: nil))
  }
}
