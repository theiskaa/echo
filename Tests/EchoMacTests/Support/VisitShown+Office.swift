import EchoUI
import EchoViewer

@testable import EchoFront
@testable import EchoMac

@MainActor
extension VisitShown {
  static func office(
    serial: Int = 1,
    letIn: Bool = true,
    ended: Bool = false,
    onStage: Bool? = nil,
    address: String = "Office",
    choiceID: String = "Office",
    device: String = "MacBook Pro"
  ) -> VisitShown {
    VisitShown(
      address: address,
      choiceID: choiceID,
      serial: serial,
      chrome: officeChrome(.connecting, device: device),
      letIn: letIn,
      ended: ended,
      onStage: onStage ?? letIn,
      pulse: 0
    )
  }

  static func officeChrome(
    _ phase: VisitPhase,
    mode: ViewerMode = .watching,
    device: String = "MacBook Pro"
  ) -> ViewerChromeState {
    ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Office", id: "", thisDevice: device, looks: MacLooks(), here: .mac),
        phase: phase,
        mode: mode,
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
    )
  }
}
