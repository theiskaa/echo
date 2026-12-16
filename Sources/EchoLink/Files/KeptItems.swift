import Foundation

/// What one transfer left in Echo's kept folder: where each item is now, and what tells the items moved, and the folder
/// made for them, apart from anything that takes their place there later, so only they are ever thrown away.
public struct KeptItems: Sendable, Equatable {
  /// An item on disk, told by its device and file number, which outlive the name it is under, and whether it is a
  /// folder.
  struct Place: Sendable, Equatable {
    let url: URL
    let device: Int
    let number: Int
    let isFolder: Bool

    /// What is at a place now, never followed through a link; nil when nothing is, or it can't be read.
    ///
    /// - Parameter url: The place.
    /// - Returns: What is there.
    static func at(_ url: URL) -> Place? {
      at(url, as: url)
    }

    /// An item and everything in it, read where it is before it moves, under the places they move to: each folder
    /// after what it holds. Nil when any of it can't be read, as then what it holds can't be told from what comes
    /// later.
    ///
    /// - Parameters:
    ///   - item: The item where it is.
    ///   - place: Where it is to move.
    /// - Returns: It and everything in it, deepest first.
    static func tree(_ item: URL, as place: URL) -> [Place]? {
      guard let top = at(item, as: place) else {
        return nil
      }
      guard top.isFolder else {
        return [top]
      }
      guard let names = try? FileManager.default.contentsOfDirectory(atPath: item.path(percentEncoded: false)) else {
        return nil
      }
      var places: [Place] = []
      for name in names {
        guard let inner = tree(item.appending(path: name), as: place.appending(path: name)) else {
          return nil
        }
        places += inner
      }
      return places + [top]
    }

    // What is at `url` now, under the place `named`.
    private static func at(_ url: URL, as named: URL) -> Place? {
      let attributes = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))
      guard let device = (attributes?[.systemNumber] as? NSNumber)?.intValue,
        let number = (attributes?[.systemFileNumber] as? NSNumber)?.intValue,
        let type = attributes?[.type] as? FileAttributeType
      else {
        return nil
      }
      return Place(url: named, device: device, number: number, isFolder: type == .typeDirectory)
    }
  }

  /// Where each item is now: in the kept folder, or where it arrived when it couldn't be moved there.
  public let urls: [URL]
  /// The folder made for them, as it was made.
  let folder: Place?
  /// The items moved into it and everything in them, as they were before they moved, each folder after what it holds.
  let moved: [Place]

  /// Items nothing was moved for: they are where they are, and nothing of them is the kept folder's to throw away.
  ///
  /// - Parameter urls: Where each is.
  public init(unmoved urls: [URL]) {
    self.init(urls: urls, folder: nil, moved: [])
  }

  init(urls: [URL], folder: Place?, moved: [Place]) {
    self.urls = urls
    self.folder = folder
    self.moved = moved
  }
}
