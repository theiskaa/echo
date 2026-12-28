import EchoWire
import Foundation
import System

extension FileStore {
  // What an item may be: read by all and written by its owner, and run by all when it came able to run. Never a
  // set-user or set-group bit.
  private static let plain = 0o644
  private static let running = 0o755

  /// A folder on this device's disk, which must exist. On a Mac, every file and folder made in it is quarantined.
  ///
  /// - Parameter root: The folder.
  /// - Returns: The store.
  public static func disk(at root: URL) -> FileStore {
    let rootPath = root.path(percentEncoded: false)
    let place: @Sendable ([String]) -> URL? = { path in
      guard fits(rootPath, path) else {
        return nil
      }
      return path.reduce(root) { $0.appending(path: $1, directoryHint: .notDirectory) }
    }
    return FileStore(
      folder: { path in
        guard let url = place(path) else {
          return false
        }
        return folder(at: url)
      },
      file: { path in
        guard let url = place(path) else {
          return nil
        }
        return file(at: url)
      },
      reopen: { path, length in
        guard let url = place(path) else {
          return nil
        }
        return reopened(url, cutTo: length)
      },
      read: { path in
        guard let url = place(path) else {
          return nil
        }
        return read(at: url)
      },
      link: { path, target in
        guard let url = place(path) else {
          return false
        }
        return link(at: url, to: target)
      },
      settle: { path, item, changed in
        guard let url = place(path) else {
          return false
        }
        return settle(url, as: item, changed: changed)
      },
      discard: {
        try? FileManager.default.removeItem(at: root)
      }
    )
  }

  private static func folder(at url: URL) -> Bool {
    tried("Making a folder") {
      try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
      try quarantine(url)
    }
  }

  private static func file(at url: URL) -> FileWrite? {
    tried("Making a file") {
      // Exclusive: nothing there is replaced, and a link there is never followed.
      let descriptor = try FileDescriptor.open(
        FilePath(url.path(percentEncoded: false)),
        .writeOnly,
        options: [.create, .exclusiveCreate, .noFollow],
        permissions: [.ownerReadWrite, .groupRead, .otherRead]
      )
      let handle = FileHandle(fileDescriptor: descriptor.rawValue, closeOnDealloc: true)
      try quarantine(url)
      return written(handle)
    }
  }

  private static func reopened(_ url: URL, cutTo length: UInt64) -> FileWrite? {
    guard let handle = opened(url, .writeOnly) else {
      return nil
    }
    let cut = tried("Cutting a file back") {
      guard try handle.seekToEnd() >= length else {
        throw CocoaError(.fileReadCorruptFile)
      }
      // Leaves the handle at the new end, where the rest is written.
      try handle.truncate(atOffset: length)
    }
    return cut ? written(handle) : nil
  }

  private static func read(at url: URL) -> FileRead? {
    guard let handle = opened(url, .readOnly) else {
      return nil
    }
    return FileRead(handle)
  }

  private static func link(at url: URL, to target: String) -> Bool {
    tried("Making a link") {
      try FileManager.default.createSymbolicLink(
        atPath: url.path(percentEncoded: false),
        withDestinationPath: target
      )
    }
  }

  private static func settle(_ url: URL, as item: FileItem, changed: UInt64) -> Bool {
    let mode =
      switch item {
      case .file(_, let runs): runs ? running : plain
      case .folder, .link: running
      }
    let attributes: [FileAttributeKey: Any] = [
      .posixPermissions: mode,
      .modificationDate: Date(timeIntervalSince1970: TimeInterval(changed)),
    ]
    return tried("Settling an item") {
      try FileManager.default.setAttributes(attributes, ofItemAtPath: url.path(percentEncoded: false))
    }
  }

  private static func written(_ handle: FileHandle) -> FileWrite {
    FileWrite(
      write: { bytes in tried("Writing a file") { try handle.write(contentsOf: bytes) } },
      close: { tried("Closing a file") { try handle.close() } }
    )
  }

  // Opens a file made earlier, never through a link and never anything but a plain file: a link put in its place
  // since is refused, not followed, and a pipe there neither blocks the open, which doesn't wait, nor is used.
  private static func opened(_ url: URL, _ mode: FileDescriptor.AccessMode) -> FileHandle? {
    let path = url.path(percentEncoded: false)
    let opened = tried("Opening a file again") {
      try FileDescriptor.open(FilePath(path), mode, options: [.noFollow, .nonBlocking])
    }
    guard let opened else {
      return nil
    }
    let handle = FileHandle(fileDescriptor: opened.rawValue, closeOnDealloc: true)
    let type = (try? FileManager.default.attributesOfItem(atPath: path))?[.type] as? FileAttributeType
    return type == .typeRegular ? handle : nil
  }

  // Everything that arrives on a Mac is quarantined, as a download is, so macOS checks a program the first time it is
  // opened. An iPhone or iPad runs no program it is handed, and has no quarantine.
  private static func quarantine(_ url: URL) throws {
    #if os(macOS)
      var url = url
      var values = URLResourceValues()
      values.quarantineProperties = [
        "LSQuarantineAgentName": "Echo",
        "LSQuarantineType": "LSQuarantineTypeOtherDownload",
      ]
      try url.setResourceValues(values)
    #endif
  }

  // What a step on the disk gives; nil once it failed, with why in the log, which never names the item.
  private static func tried<Value>(_ step: StaticString, _ body: () throws -> Value) -> Value? {
    do {
      return try body()
    } catch {
      Log.files.notice("\(step, privacy: .public) failed: \(error.logged, privacy: .public)")
      return nil
    }
  }

  private static func tried(_ step: StaticString, _ body: () throws -> Void) -> Bool {
    let done: Void? = tried(step, body)
    return done != nil
  }
}
