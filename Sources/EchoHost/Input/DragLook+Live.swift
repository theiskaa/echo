import AppKit

extension DragLook {
  // A promised file on a pasteboard: the type `NSFilePromiseProvider` gives each promise it writes.
  private static let promised = NSPasteboard.PasteboardType("com.apple.pasteboard.promised-file-content-type")

  /// The system's drag pasteboard, which every app may read without asking. It holds the last drag until another
  /// begins, so only its change count since a press tells a drag begun under that press. Its items took 3 to 6 ms to
  /// read, measured on macOS 27, on the main actor. The count is read where it is asked for, as each primary press
  /// waits for it: a median of 11 µs and 13 µs at the 95th percentile, whatever the main thread did, where a hop to it
  /// took 49 and 84 µs idle, 92 µs and 4.6 ms with it busy for 8 of every 20 ms, and 225 ms while it was held for 250,
  /// in a release build of the read alone on macOS 27. Apple says nothing of pasteboards off the main thread: 3.4
  /// million counts read on eight threads beside 20,000 writes on the main one never failed, and none was behind a
  /// change another process had made.
  static let live = DragLook(
    count: { NSPasteboard(name: .drag).changeCount },
    named: { await MainActor.run { named(on: NSPasteboard(name: .drag)) } }
  )

  @MainActor
  private static func named(on pasteboard: NSPasteboard) -> Named {
    read(
      count: { pasteboard.changeCount },
      items: {
        let items = pasteboard.pasteboardItems ?? []
        let promises = items.filter { $0.types.contains(promised) }
          .count
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let files = pasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
        return (files, promises)
      }
    )
  }
}
