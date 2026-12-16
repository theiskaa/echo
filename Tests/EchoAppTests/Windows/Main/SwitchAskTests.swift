import EchoFront
import EchoLink
import EchoUI
import Testing

@testable import EchoApp

@MainActor
struct SwitchAskTests {
  private let ask = SwitchAsk(choiceID: "Studio", visit: 1)
  private let macs = [listed("Office"), listed("Studio")]

  private static func listed(_ name: String, at address: String? = nil) -> ListedMac {
    let address = address ?? name
    return ListedMac(id: address, name: name, address: address, online: true, sharing: true, otherKey: false)
  }

  private func visit(serial: Int = 1, letIn: Bool = true, ended: Bool = false, onStage: Bool = true) -> VisitShown {
    VisitShown(
      address: "Office",
      choiceID: "Office",
      serial: serial,
      chrome: ViewerPresenter.chrome(
        ChromeFacts(
          macs: VisitMacs(own: "Office", id: "", thisDevice: "MacBook Pro", looks: MacLooks(), here: .mac),
          phase: .connecting,
          mode: .watching,
          scale: .fit,
          showsStats: false,
          connectingShown: true,
          reconnectingShown: false,
          stillWaiting: false,
          passingNote: nil,
          pairAgainFailed: nil,
          routed: false,
          keys: ControlShortcut.standard.shown,
          keysCapped: ControlShortcut.standard.capped
        )
      ),
      letIn: letIn,
      ended: ended,
      onStage: onStage,
      pulse: 0
    )
  }

  @Test("the Mac picked is found by its choice wherever it is listed, and not while it isn't")
  func destination() {
    #expect(ask.destination(in: macs)?.name == "Studio")
    #expect(ask.destination(in: [Self.listed("Office")]) == nil)
  }

  @Test("the question shows over its own visit once it let this Mac in, before its first picture too, until it ends")
  func prompting() {
    #expect(ask.prompting(over: visit(), in: macs)?.name == "Studio")
    #expect(ask.prompting(over: visit(onStage: false), in: macs)?.name == "Studio")
    #expect(ask.prompting(over: visit(letIn: false, onStage: false), in: macs) == nil)
    #expect(ask.prompting(over: visit(ended: true, onStage: false), in: macs) == nil)
    #expect(ask.prompting(over: visit(serial: 2), in: macs) == nil)
    #expect(ask.prompting(over: nil, in: macs) == nil)
    #expect(ask.prompting(over: visit(), in: [Self.listed("Office")]) == nil)
  }

  @Test("Switch opens the Mac picked over its own visit however that visit stands, and nothing over another")
  func confirming() {
    #expect(ask.confirming(over: visit(), in: macs)?.name == "Studio")
    #expect(ask.confirming(over: visit(letIn: false, onStage: false), in: macs)?.name == "Studio")
    #expect(ask.confirming(over: visit(ended: true, onStage: false), in: macs)?.name == "Studio")
    #expect(ask.confirming(over: visit(serial: 2), in: macs) == nil)
    #expect(ask.confirming(over: nil, in: macs) == nil)
    #expect(ask.confirming(over: visit(), in: [Self.listed("Office")]) == nil)
  }

  @Test("the question waits only while its own visit's picture has the card and the visit hasn't ended")
  func stays() {
    #expect(ask.stays(with: visit()))
    #expect(!ask.stays(with: visit(onStage: false)))
    #expect(!ask.stays(with: visit(ended: true)))
    #expect(!ask.stays(with: visit(serial: 2)))
    #expect(!ask.stays(with: nil))
  }
}
