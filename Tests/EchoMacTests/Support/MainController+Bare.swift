import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoUI
import EchoViewer
import Foundation

@testable import EchoFront
@testable import EchoMac

extension MainController {
  /// The main window's controller over a bare pane and an app that finds no Macs by itself: this Mac as `thisMac`
  /// says, its visits dialling as `dial` does and waiting on a clock only a test moves, full screen as
  /// `toggleFullScreen` does, Setup opening as `openSetup` does, the code for an iPhone or iPad as `openPairCode`
  /// does, and Allow… and Reopen as `settings` does.
  ///
  /// - Parameters:
  ///   - preferences: The person's choices.
  ///   - thisMac: This Mac, or why it can't be read, when no visit can open.
  ///   - nearby: This network's Macs; by default none.
  ///   - dial: How a visit reaches its Mac; by default it finds nobody.
  ///   - visit: The visit as it shows when the window starts following it, set as is; nil for whatever the visit shows.
  ///   - toggleFullScreen: What entering or leaving full screen does.
  ///   - openSetup: What opening Setup does.
  ///   - openPairCode: What bringing up the code does.
  ///   - settings: What a button in Settings does, such as Allow….
  /// - Returns: The controller.
  static func bare(
    _ preferences: Preferences,
    thisMac: Result<ThisMac, LinkError> = .failure(.identityUnavailable),
    nearby: Nearby = Nearby { [] },
    dial: @escaping ViewerSession.Dial = { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) },
    visit: VisitShown? = nil,
    toggleFullScreen: @escaping () -> Void = {},
    openSetup: @escaping () -> Void = {},
    openPairCode: @escaping () -> Void = {},
    settings: @escaping (SettingsEvent) -> Void = { _ in }
  ) -> MainController {
    let nowhere = FileManager.default.temporaryDirectory.appending(path: "echo-tests-main-nowhere")
    let hidden = HiddenWindows()
    let pane = PicturePane.bare(preferences, leftOut: hidden)
    let clock = ManualClock()
    let echo = EchoController(
      thisMac: thisMac,
      tailnet: Tailnet { [] },
      nearby: nearby,
      preferences: preferences,
      hidden: hidden,
      makeViewer: { thisMac, onChange in
        ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: pane,
          dial: dial,
          signals: .coolMac,
          clock: clock,
          asks: ViewerAsks(present: {}, download: {}, changed: onChange)
        )
      },
      folders: DropFolders(arrivals: nowhere, kept: nowhere, sent: nowhere)
    )
    if let visit {
      echo.viewer?.visit.shown = visit
    }
    return MainController(
      echo: echo,
      preferences: preferences,
      permissions: PermissionWatch(),
      pane: pane,
      router: PanelRouter(
        echo: echo,
        checkUpdates: {},
        open: { echo.open($0) },
        openSettings: { _ in },
        openSetup: openSetup,
        openEcho: {},
        openPairCode: openPairCode,
        settings: settings
      ),
      toggleFullScreen: toggleFullScreen
    )
  }
}
