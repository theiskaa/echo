import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire

extension VisitShown {
  /// A visit to Studio in `phase`, as the window shows it once connecting has shown, watching.
  ///
  /// - Parameters:
  ///   - phase: Where the visit stands.
  ///   - choiceID: What the visit knows Studio by.
  ///   - address: Where it was opened.
  /// - Returns: The visit as shown.
  static func studio(_ phase: VisitPhase, choiceID: String, address: String = "Studio.local") -> VisitShown {
    let (letIn, ended) =
      switch phase {
      case .connecting, .waiting: (false, false)
      case .connected, .reconnecting: (true, false)
      case .ended: (false, true)
      }
    let chrome = ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Studio", id: choiceID, thisDevice: "iPad", looks: MacLooks(), here: .iPad),
        phase: phase,
        mode: .watching,
        scale: .fit,
        showsStats: false,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: "",
        keysCapped: ""
      )
    )
    return VisitShown(
      address: address,
      choiceID: choiceID,
      serial: 1,
      chrome: chrome,
      letIn: letIn,
      ended: ended,
      unanswered: phase == .ended(.cantReach(afterDrop: false)),
      onStage: chrome.hasPicture,
      pulse: 0,
      icon: .macStudio
    )
  }
}

extension Watching {
  /// What Studio shows once it let the visit in and its picture has drawn.
  static var studio: Watching {
    var watching = Watching(name: "Studio")
    watching.display = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 3456,
      pixelHeight: 2234,
      pointWidth: 1728,
      pointHeight: 1117
    )
    watching.pictureShown = true
    return watching
  }
}
