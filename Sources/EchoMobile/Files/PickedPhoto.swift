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
      try copied(received.file, into: PickedCopy.folder)
    }
  }

  /// Copies a file the picker handed over into a new folder of Echo's own, under its own name; the folder goes again
  /// if the copy fails, as no one else would ever remove it.
  ///
  /// - Parameters:
  ///   - file: The file handed over.
  ///   - made: Makes the folder; nil if it can't be made.
  /// - Returns: The copy.
  /// - Throws: When the folder can't be made or the copy fails.
  static func copied(_ file: URL, into made: () -> URL?) throws -> PickedPhoto {
    guard let folder = made() else {
      throw CocoaError(.fileWriteUnknown)
    }
    let copy = folder.appending(path: file.lastPathComponent)
    do {
      try FileManager.default.copyItem(at: file, to: copy)
    } catch {
      try? FileManager.default.removeItem(at: folder)
      throw error
    }
    return PickedPhoto(file: copy)
  }
}
