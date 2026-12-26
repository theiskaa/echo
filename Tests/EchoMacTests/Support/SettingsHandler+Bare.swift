import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import Foundation

@testable import EchoMac

extension SettingsHandler {
  /// The handler Settings and the introduction use, over `preferences`, with no Mac of its own to share, no login item,
  /// and a guide that never opens: what a choice does to the person's choices is the app's own.
  ///
  /// - Parameters:
  ///   - preferences: The person's choices.
  ///   - echo: The app's state; one with no key unless given.
  ///   - checkForUpdates: Looks for an update; nothing unless given.
  ///   - openList: Opens a permission's list in System Settings; nothing unless given.
  /// - Returns: The handler.
  static func bare(
    _ preferences: Preferences,
    echo: EchoController? = nil,
    checkForUpdates: @escaping () -> Void = {},
    openList: @escaping (URL) -> Void = { _ in }
  ) -> SettingsHandler {
    let nowhere = FileManager.default.temporaryDirectory.appending(path: "echo-tests-settings-nowhere")
    let hidden = HiddenWindows()
    let pane = PicturePane.bare(preferences, leftOut: hidden)
    let echo =
      echo
      ?? EchoController(
        thisMac: .failure(.identityUnavailable),
        tailnet: Tailnet { [] },
        nearby: Nearby { [] },
        preferences: preferences,
        hidden: hidden,
        makeViewer: { thisMac, onChange in
          ViewerController(
            thisMac: thisMac,
            preferences: preferences,
            pane: pane,
            signals: .coolMac,
            asks: ViewerAsks(present: {}, download: {}, changed: onChange)
          )
        },
        folders: DropFolders(arrivals: nowhere, kept: nowhere, sent: nowhere)
      )
    let permissions = PermissionWatch()
    let configuration = Configuration.fixture(source: nil)
    return SettingsHandler(
      echo: echo,
      preferences: preferences,
      permissions: permissions,
      loginItem: LoginItemState(LoginItem(status: { (false, false) }, set: { _ in false }, openApproval: {})),
      configuration: configuration,
      guide: Later {
        GuideController(
          echo: echo,
          permissions: permissions,
          preferences: preferences,
          configuration: configuration,
          reopen: {},
          bringBack: { _ in },
          openList: { _ in }
        )
      },
      shortcut: ShortcutRecorder(preferences: preferences) { [] },
      checkForUpdates: checkForUpdates,
      openList: openList
    )
  }
}
