import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import Foundation

@testable import EchoApp

extension EchoController {
  /// Echo without this Mac's key, over `preferences`: nothing is shared or opened, so only its own state moves.
  static func keyless(_ preferences: Preferences) -> EchoController {
    make(thisMac: .failure(.identityUnavailable), preferences: preferences)
  }

  /// Echo with a key and the paired Macs `store` keeps, over `preferences`.
  static func keyed(
    _ store: PairedMacsStore,
    preferences: Preferences,
    keyMoved: Bool = false
  ) -> EchoController {
    let thisMac = ThisMac(name: "home", identity: Identity.sample("home"), store: store, keyMoved: keyMoved)
    return make(thisMac: .success(thisMac), preferences: preferences)
  }

  private static func make(thisMac: Result<ThisMac, LinkError>, preferences: Preferences) -> EchoController {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return EchoController(
      thisMac: thisMac,
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: preferences,
      hidden: HiddenWindows(),
      makeViewer: { thisMac, onChange in
        ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: .bare(preferences),
          signals: .coolMac,
          asks: ViewerAsks(present: {}, download: {}, changed: onChange)
        )
      },
      folders: DropFolders(
        arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
        kept: folder.appending(path: "Dropped", directoryHint: .isDirectory)
      )
    )
  }
}
