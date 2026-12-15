import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire

extension ViewerChromeState {
  /// Studio's visit from this device once its picture has drawn, watching or controlling.
  ///
  /// - Parameter mode: Watching or controlling.
  /// - Returns: The visit's chrome.
  static func studio(_ mode: ViewerMode) -> ViewerChromeState {
    studio(mode) { .connected($0) }
  }

  /// Studio's visit from this device in `phase`, watching or controlling, its picture drawn or waiting for its first
  /// frame again.
  ///
  /// - Parameters:
  ///   - mode: Watching or controlling, as the person chose.
  ///   - pictureShown: Whether the session's picture has drawn.
  ///   - waitShown: Whether a wait for the picture has lasted long enough to say so.
  ///   - phase: The visit's phase, with the session's picture.
  /// - Returns: The visit's chrome.
  static func studio(
    _ mode: ViewerMode,
    pictureShown: Bool = true,
    waitShown: Bool = true,
    phase: (Watching) -> VisitPhase
  ) -> ViewerChromeState {
    var watching = Watching(name: "Studio")
    watching.display = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 3456,
      pixelHeight: 2234,
      pointWidth: 1728,
      pointHeight: 1117
    )
    watching.pictureShown = pictureShown
    return ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Studio", id: "studio", thisDevice: "iPad", looks: MacLooks(), here: .iPad),
        phase: phase(watching),
        mode: mode,
        scale: .fit,
        showsStats: false,
        connectingShown: waitShown,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: "⌘/",
        keysCapped: "⌘ /"
      )
    )
  }
}
