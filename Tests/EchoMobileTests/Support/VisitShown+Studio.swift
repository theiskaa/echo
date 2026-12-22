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
    let chrome = ViewerChromeState.studioChrome(phase, id: choiceID)
    return VisitShown(
      address: address,
      choiceID: choiceID,
      serial: 1,
      chrome: chrome,
      letIn: letIn,
      ended: ended,
      unanswered: phase == .ended(.cantReach(afterDrop: false)),
      pairing: phase.isPairing,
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
    watching.display = DisplayInfo.retina16
    watching.pictureShown = true
    return watching
  }
}
