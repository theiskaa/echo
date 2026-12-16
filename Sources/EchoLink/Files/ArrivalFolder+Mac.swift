#if os(macOS)
  import AppKit

  extension ArrivalFolder {
    /// Files that arrive in a folder of Echo's own (``disk(at:keep:reveal:cleared:)``), kept once whole in Echo's kept
    /// folder for as long as ``KeptFolder`` keeps them, and shown in Finder.
    ///
    /// - Parameters:
    ///   - folder: The session's folder, inside Echo's own in Application Support.
    ///   - kept: Echo's kept folder.
    /// - Returns: The folder.
    public static func disk(at folder: URL, keeping kept: URL) -> ArrivalFolder {
      disk(
        at: folder,
        keep: { KeptFolder.keep($0, in: kept, now: .now).urls },
        reveal: { items in
          let there = items.filter { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
          await MainActor.run {
            NSWorkspace.shared.activateFileViewerSelecting(there)
          }
        },
        cleared: { KeptFolder.prune(kept, now: .now) }
      )
    }
  }
#endif
