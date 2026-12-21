import Foundation

@testable import EchoFront

extension VisitFiles {
  // Whether a drop on the picture now was read, as a drop the picture takes is; it reads nothing to send.
  func readsDrop() -> Bool {
    var read = false
    drop(x: 10, y: 10) {
      read = true
      return nil
    }
    return read
  }

  // A file named `name` on this device, in a folder of its own.
  static func sampleFile(_ name: String = "Notes.txt") throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: name)
    try Data("notes".utf8)
      .write(to: file)
    return file
  }
}
