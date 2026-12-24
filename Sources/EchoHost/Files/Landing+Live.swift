import CoreGraphics
import EchoLink
import Foundation

extension Landing {
  // Only the person here may look in what is arriving.
  private static let ownerOnly = 0o700

  /// Files that arrive in a folder of Echo's own, made as the first one comes and removed as the session ends, and kept
  /// once whole in Echo's kept folder; a drop the link cut waits in a folder of held drops; files sent to be kept go
  /// into the person's folder for them, as ``SavedFolder`` saves, never through a link.
  ///
  /// - Parameters:
  ///   - folder: The session's folder, inside Echo's own in Application Support.
  ///   - held: The folder where drops the link cut wait to be taken up, beside the sessions' folders.
  ///   - kept: Echo's kept folder.
  ///   - sent: Where files sent to be kept go: Echo in the person's Downloads.
  /// - Returns: The landing.
  static func live(at folder: URL, holding held: URL, keeping kept: URL, sending sent: URL) -> Landing {
    Landing(
      folder: .disk(at: folder, keeping: kept),
      spot: { spot(at: $0) },
      save: { save($0, into: $1) },
      saveSent: { SavedFolder.save($0, in: sent) },
      hold: { move($0, into: held) },
      adopt: { move($0, into: folder) }
    )
  }

  // A transfer's folder moved, under its own name, into another folder of Echo's, made only for the person here if it
  // isn't there yet.
  private static func move(_ transfer: URL, into parent: URL) -> (store: FileStore, folder: URL)? {
    let manager = FileManager.default
    let attributes: [FileAttributeKey: Any] = [.posixPermissions: ownerOnly]
    let place = parent.appending(path: transfer.lastPathComponent, directoryHint: .isDirectory)
    guard (try? manager.createDirectory(at: parent, withIntermediateDirectories: true, attributes: attributes)) != nil,
      (try? manager.moveItem(at: transfer, to: place)) != nil
    else {
      return nil
    }
    return (FileStore.disk(at: place), place)
  }

  // The window at the point, as the window server lists them front to back: one of Echo's own; the desktop, below
  // every window, whose folder is known; or another app's, Finder's too, whose windows don't say their folder.
  private static func spot(at point: CGPoint) -> DropSpot {
    guard let window = FrontWindow.at(point, in: ScreenWindows.listed()) else {
      return DropSpot()
    }
    if window.owner == ProcessInfo.processInfo.processIdentifier {
      return DropSpot(window: window.number, isEcho: true)
    }
    if window.isDesktop {
      return DropSpot(window: window.number, folder: URL.desktopDirectory)
    }
    return DropSpot(window: window.number)
  }

  // Each item under the first free name in the folder: moved, as it is Echo's own copy; those a link in them names at
  // the top together, in one folder (``SavedFolder/together(_:)``). The first that can't be moved ends it.
  private static func save(_ items: [URL], into folder: URL) -> KeptItems {
    let items = SavedFolder.together(items)
    var moved: [URL] = []
    for item in items {
      guard let place = saved(item, into: folder) else {
        break
      }
      moved.append(place)
    }
    return KeptItems(moved: moved, left: Array(items.dropFirst(moved.count)))
  }

  private static func saved(_ item: URL, into folder: URL) -> URL? {
    let name = item.lastPathComponent
    let numbered = (2...FreeName.most).lazy
      .map { FreeName.numbered(name, $0) }
    for candidate in [name] + numbered {
      let place = folder.appending(path: candidate)
      do {
        try FileManager.default.moveItem(at: item, to: place)
        return place
      } catch CocoaError.fileWriteFileExists {
        continue
      } catch {
        return nil
      }
    }
    return nil
  }
}
