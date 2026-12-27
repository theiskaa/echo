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
  /// `toggleFullScreen` does, the page to add a Mac opening as `addMac` does, the code for an iPhone or iPad as
  /// `openPairCode` does, and Allow… and Reopen as `settings` does. The person has been through the introduction
  /// unless told otherwise, and nothing waits on the real clock.
  ///
  /// - Parameters:
  ///   - preferences: The person's choices.
  ///   - thisMac: This Mac, or why it can't be read, when no visit can open.
  ///   - introduced: Whether a person new to Echo, by `preferences`, has been through the introduction already.
  ///   - nearby: This network's Macs; by default none.
  ///   - serving: How sharing runs.
  ///   - dial: How a visit reaches its Mac; by default it finds nobody.
  ///   - visit: The visit as it shows when the window starts following it, set as is; nil for whatever the visit shows.
  ///   - toggleFullScreen: What entering or leaving full screen does.
  ///   - addMac: What opening the page to add a Mac does.
  ///   - openPairCode: What bringing up the code does.
  ///   - settings: What a button in Settings does, such as Allow…, in the sidebar or the introduction.
  ///   - checkUpdates: What checking for a newer Echo as the introduction ends does.
  ///   - permissions: Where each permission stands; by default as macOS says of the tests.
  ///   - pause: How the introduction waits; by default without end.
  /// - Returns: The controller.
  static func bare(
    _ preferences: Preferences,
    thisMac: Result<ThisMac, LinkError> = .failure(.identityUnavailable),
    introduced: Bool = true,
    nearby: Nearby = Nearby { [] },
    serving: Serving = .live,
    dial: @escaping ViewerSession.Dial = { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) },
    visit: VisitShown? = nil,
    toggleFullScreen: @escaping () -> Void = {},
    addMac: @escaping () -> Void = {},
    openPairCode: @escaping () -> Void = {},
    settings: @escaping (SettingsEvent) -> Void = { _ in },
    checkUpdates: @escaping () -> Void = {},
    permissions: PermissionWatch = PermissionWatch(),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never
  ) -> MainController {
    if introduced {
      preferences.shared.introduction.resolve(paired: true)
    }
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
      folders: .nowhere,
      serving: serving
    )
    if let visit {
      echo.viewer?.visit.shown = visit
    }
    let configuration = Configuration.fixture(source: nil)
    return MainController(
      echo: echo,
      preferences: preferences,
      permissions: permissions,
      configuration: configuration,
      introduction: IntroductionController(
        echo: echo,
        preferences: preferences,
        permissions: permissions,
        configuration: configuration,
        presence: Presence(from: .at(locked: false, onConsole: true)),
        clock: AppClock(now: { .now }, pause: pause),
        settings: settings,
        checkUpdates: checkUpdates
      ),
      pane: pane,
      router: PanelRouter(
        echo: echo,
        checkUpdates: {},
        open: { echo.open($0) },
        openSettings: { _ in },
        addMac: addMac,
        openEcho: {},
        openPairCode: openPairCode,
        settings: settings
      ),
      toggleFullScreen: toggleFullScreen
    )
  }
}
