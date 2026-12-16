import EchoFront
import EchoHost
import EchoLink
import Foundation

@testable import EchoApp

extension EchoController {
  /// Echo without this Mac's key, over `preferences`: nothing is shared or opened, so only its own state moves.
  static func keyless(_ preferences: Preferences) -> EchoController {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return EchoController(
      thisMac: .failure(.identityUnavailable),
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: preferences,
      hidden: HiddenWindows(),
      makeViewer: { _, _ in preconditionFailure("No viewer is made without this Mac's key") },
      folders: DropFolders(
        arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
        kept: folder.appending(path: "Dropped", directoryHint: .isDirectory)
      )
    )
  }
}
