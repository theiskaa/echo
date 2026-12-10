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
    return ViewerPresenter.chrome(
      macs: VisitMacs(own: "Studio", id: "studio", thisMac: "iPad", looks: MacLooks(), here: .iPad),
      phase: .connected(watching),
      mode: mode,
      scale: .fit,
      showsStats: false,
      connectingShown: true,
      reconnectingShown: false,
      stillWaiting: false,
      passingNote: nil,
      pairAgainFailed: nil,
      routed: false,
      keys: "⌃⌘`",
      keysCapped: "⌃ ⌘ `"
    )
  }
}
