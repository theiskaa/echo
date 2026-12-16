import Foundation

/// What one transfer left in Echo's kept folder: where each item is now, and what tells the items moved, and the folder
/// made for them, apart from anything that takes their place there later, so only they are ever thrown away.
public struct KeptItems: Sendable, Equatable {
  /// An item on disk, told by its device and file number, which outlive the name it is under.
  struct Place: Sendable, Equatable {
    let url: URL
    let device: Int
    let number: Int

    /// What is at a place now, never followed through a link; nil when nothing is, or it can't be read.
    ///
    /// - Parameter url: The place.
    /// - Returns: What is there.
    static func at(_ url: URL) -> Place? {
      let attributes = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))
      guard let device = (attributes?[.systemNumber] as? NSNumber)?.intValue,
        let number = (attributes?[.systemFileNumber] as? NSNumber)?.intValue
      else {
        return nil
      }
      return Place(url: url, device: device, number: number)
    }
  }

  /// Where each item is now: in the kept folder, or where it arrived when it couldn't be moved there.
  public let urls: [URL]
  /// The folder made for them, as it was made.
  let folder: Place?
  /// The items moved into it, as they were moved.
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
