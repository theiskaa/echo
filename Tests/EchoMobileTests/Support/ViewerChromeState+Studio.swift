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
    var watching = Watching.studio
    watching.pictureShown = pictureShown
    return studioChrome(phase(watching), mode: mode, connecting: waitShown, keys: "⌘/", capped: "⌘ /")
  }

  static func studioChrome(
    _ phase: VisitPhase,
    id: String = "studio",
    device: String = "iPad",
    mode: ViewerMode = .watching,
    scale: ViewerScale = .fit,
    stats: Bool = false,
    connecting: Bool = true,
    reconnecting: Bool = false,
    keys: String = "",
    capped: String = "",
    saving: SavingShown? = nil
  ) -> ViewerChromeState {
    ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "Studio", id: id, thisDevice: device, looks: MacLooks(), here: .iPad),
        phase: phase,
        mode: mode,
        scale: scale,
        showsStats: stats,
        connectingShown: connecting,
        reconnectingShown: reconnecting,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: keys,
        keysCapped: capped,
        saving: saving
      )
    )
  }
}
