import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import Foundation

@testable import EchoApp

extension SettingsHandler {
  /// The handler Setup and Settings use, over `preferences`, with no Mac of its own to share, no login item, and a
  /// guide that never opens: what a choice does to the person's choices is the app's own.
  ///
  /// - Parameter preferences: The person's choices.
  /// - Returns: The handler.
  static func bare(_ preferences: Preferences) -> SettingsHandler {
    let nowhere = FileManager.default.temporaryDirectory.appending(path: "echo-tests-settings-nowhere")
    let hidden = HiddenWindows()
    let pane = PicturePane.bare(preferences, leftOut: hidden)
    let echo = EchoController(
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
      loginItem: LoginItemState(LoginItem(isOn: { false }, set: { _ in false }, waits: { false }, openApproval: {})),
      configuration: configuration,
      guide: GuideController(
        echo: echo,
        permissions: permissions,
        preferences: preferences,
        configuration: configuration,
        reopen: {},
        bringBack: { _ in }
      ),
      shortcut: ShortcutRecorder(preferences: preferences) { [] },
      hidden: hidden,
      presence: Presence(from: .at(locked: false, onConsole: true))
    )
  }
}
