import Foundation

extension ArrivalFolder {
  // Only the person here may look in what is arriving.
  private static let ownerOnly = 0o700

  /// Files that arrive in a folder of Echo's own, made as the first one comes, each transfer in a folder of its own
  /// inside it, and removed by ``clear`` with everything still arriving there; what arrived whole is kept by `keep`
  /// before it is handed over. Room is read where they arrive, anew each time.
  ///
  /// - Parameters:
  ///   - folder: The folder of one session or visit, where files arrive.
  ///   - keep: Moves items that arrived whole to where they stay: those moved, and those left where they arrived.
  ///   - reveal: Shows items to the person; nothing unless said.
  ///   - cleared: Done once the folder is gone, never while it couldn't be removed; nothing unless said.
  /// - Returns: The folder.
  public static func disk(
    at folder: URL,
    keep: @escaping @Sendable ([URL]) -> KeptItems,
    reveal: @escaping @Sendable ([URL]) async -> Void = { _ in },
    cleared: @escaping @Sendable () -> Void = {}
  ) -> ArrivalFolder {
    let made: @Sendable () -> Bool = {
      let attributes: [FileAttributeKey: Any] = [.posixPermissions: ownerOnly]
      let made: Void? = try? FileManager.default
        .createDirectory(at: folder, withIntermediateDirectories: true, attributes: attributes)
      return made != nil
    }
    return ArrivalFolder(
      room: {
        guard made() else {
          return nil
        }
        // A URL keeps the first answer it gave, so a copy that has none is asked.
        var fresh = folder
        fresh.removeAllCachedResourceValues()
        let values = try? fresh.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
      },
      arrival: {
        let arrival = folder.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        guard made(),
          (try? FileManager.default.createDirectory(at: arrival, withIntermediateDirectories: false)) != nil
        else {
          return nil
        }
        return (FileStore.disk(at: arrival), arrival)
      },
      keep: keep,
      reveal: reveal,
      clear: {
        do {
          try FileManager.default.removeItem(at: folder)
        } catch CocoaError.fileNoSuchFile {
          // Never made, or gone already: nothing is left there.
        } catch {
          return
        }
        cleared()
      }
    )
  }
}
