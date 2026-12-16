import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A photo or video the Photos picker handed over as its original file, under its own name, moved out of the place the
/// picker takes back.
nonisolated struct PickedPhoto: Transferable {
  /// Where it is now.
  let file: URL

  static var transferRepresentation: some TransferRepresentation {
    FileRepresentation(importedContentType: .item) { received in
      guard let folder = PickedCopy.folder() else {
        throw CocoaError(.fileWriteUnknown)
      }
      let file = folder.appending(path: received.file.lastPathComponent)
      try FileManager.default.copyItem(at: received.file, to: file)
      return PickedPhoto(file: file)
    }
  }
}
