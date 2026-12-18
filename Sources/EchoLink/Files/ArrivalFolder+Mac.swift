#if os(macOS)
  import AppKit

  extension ArrivalFolder {
    /// Files that arrive in a folder of Echo's own (``disk(at:keep:reveal:cleared:)``), kept once whole in Echo's kept
    /// folder for as long as ``KeptFolder`` keeps them, and shown in Finder. Each clear prunes the kept folder, whether
    /// or not what was still arriving could be removed.
    ///
    /// - Parameters:
    ///   - folder: The session's folder, inside Echo's own in Application Support.
    ///   - kept: Echo's kept folder.
    /// - Returns: The folder.
    public static func disk(at folder: URL, keeping kept: URL) -> ArrivalFolder {
      var arrivals = disk(
        at: folder,
        keep: { KeptFolder.keep($0, in: kept, now: .now) },
        reveal: { items in
          let there = items.filter { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
          await MainActor.run {
            NSWorkspace.shared.activateFileViewerSelecting(there)
          }
        }
      )
      let clear = arrivals.clear
      arrivals.clear = {
        clear()
        KeptFolder.prune(kept, now: .now)
      }
      return arrivals
    }
  }
#endif
