import Foundation

@testable import EchoMac

extension DropFolders {
  /// The folders of every test that keeps no files: one place for them all, as each run made in a folder of its own
  /// stays behind in the temporary folder.
  static var nowhere: DropFolders {
    let folder = FileManager.default.temporaryDirectory.appending(path: "echo-tests-nowhere")
    return DropFolders(
      arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
      kept: folder.appending(path: "Dropped", directoryHint: .isDirectory),
      sent: folder.appending(path: "Sent", directoryHint: .isDirectory)
    )
  }
}
