import EchoLink
import EchoWire
import Foundation

/// Files or a picture copied on this Mac, or files dragged out of the picture, walked as they will be sent: what the
/// viewer may fetch while it is the offer standing.
struct Offered: Sendable {
  /// What a copy became: files or a picture to offer, files that can't be, which the viewer is told, or nothing.
  enum Look: Sendable {
    case offered(Offered)
    case unreadable
    case none

    /// Whether it is files that can't be offered.
    var isUnreadable: Bool {
      if case .unreadable = self {
        return true
      }
      return false
    }
  }

  /// Copied files, a copied picture, or files dragged out of the picture.
  let purpose: FilePurpose
  /// The entries, as they go.
  let walk: FileWalk
  /// Where the files are read: the disk, or the picture's bytes.
  let source: FileSource

  /// Walks what was copied, never on the main actor: the files where they are, or the picture from memory.
  ///
  /// - Parameters:
  ///   - copy: The copy.
  ///   - files: Where copied files are read; the disk outside tests.
  ///   - stops: Whether to stop looking, asked before each item, when what it says stands for nothing; never
  ///     unless said.
  /// - Returns: What it became: files that can't all be looked at, or are more than a transfer carries, aren't
  ///   offered; nor a picture larger than one is held, or anything else.
  static func look(at copy: ClipboardCopy, files: FileSource, stops: () -> Bool = { false }) -> Look {
    switch copy {
    case .files(let copied):
      let walked = walked(copied, as: .pastedFiles, files: files, stops: stops)
      return walked.map(Look.offered) ?? .unreadable
    case .picture(let png):
      guard UInt64(png.count) <= HeldPicture.longest else {
        return .none
      }
      let url = URL(filePath: "/")
        .appending(path: HeldPicture.name, directoryHint: .notDirectory)
      let source = FileSource.bytes(png, at: url)
      return .offered(Offered(purpose: .pastedPicture, walk: FileWalk([url], source: source), source: source))
    case .text, .notAllowed, .unusable:
      return .none
    }
  }

  /// Walks files as they will be sent, never on the main actor.
  ///
  /// - Parameters:
  ///   - urls: The files.
  ///   - purpose: Why they go.
  ///   - files: Where they are read; the disk outside tests.
  ///   - stops: Whether to stop walking, asked before each item.
  /// - Returns: Them, walked; nil when they can't all be looked at, are none, are more than a transfer carries, or the
  ///   walk was stopped.
  static func walked(
    _ urls: [URL],
    as purpose: FilePurpose,
    files: FileSource,
    stops: () -> Bool
  ) -> Offered? {
    let walk = FileWalk(urls, source: files, stops: stops)
    guard !walk.stopped, walk.unreadable == nil, !walk.tooMany, !walk.items.isEmpty else {
      return nil
    }
    return Offered(purpose: purpose, walk: walk, source: files)
  }

  /// The offer the viewer is sent, under this number; nil when the walk doesn't fit one.
  ///
  /// - Parameter id: Its number in the session.
  /// - Returns: The message.
  func message(_ id: UInt32) -> FilesOffered? {
    FilesOffered(
      id: id,
      purpose: purpose,
      items: UInt32(walk.items.count),
      bytes: walk.bytes,
      name: walk.roots.first ?? ""
    )
  }

  /// The offer that starts the transfer on a fetch: the numbers that were offered.
  var offer: FileOffer? {
    FileOffer(purpose: purpose, items: UInt32(walk.items.count), bytes: walk.bytes, name: walk.roots.first ?? "")
  }
}
