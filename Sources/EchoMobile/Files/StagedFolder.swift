import Foundation
import Synchronization

/// A folder of Echo's own holding the copies made for a paste, kept while anything may still send from it: the paste,
/// while its files may go again, and each transfer of them. It goes as the last lets go, so a newer paste never takes
/// away the files of an earlier one still on its way.
nonisolated final class StagedFolder: Sendable {
  /// The folder.
  let url: URL
  private let holders = Mutex(1)

  /// A folder held by the one who made it.
  ///
  /// - Parameter url: The folder.
  init(_ url: URL) {
    self.url = url
  }

  /// One more holds the folder, as a transfer of its files begins.
  ///
  /// - Returns: What lets go of this hold, once however often it is called.
  func hold() -> @Sendable () -> Void {
    holders.withLock { $0 += 1 }
    let held = Mutex(true)
    return { [self] in
      let holding = held.withLock { held in
        defer { held = false }
        return held
      }
      if holding {
        letGo()
      }
    }
  }

  /// One who held the folder lets go of it: it goes once nobody holds it.
  func letGo() {
    let left = holders.withLock { holders in
      holders -= 1
      return holders
    }
    if left == 0 {
      ItemHandOver.remove(url)
    }
  }
}
