import EchoModel

@testable import EchoFront

extension VisitShown {
  static func connected(
    at address: String,
    choiceID: String? = nil,
    chrome: ViewerChromeState = ChromeFacts.chrome(.connected(.sample())),
    ended: Bool = false
  ) -> VisitShown {
    VisitShown(
      address: address,
      choiceID: choiceID ?? address,
      serial: 1,
      chrome: chrome,
      letIn: true,
      ended: ended,
      onStage: true,
      pulse: 0
    )
  }
}
