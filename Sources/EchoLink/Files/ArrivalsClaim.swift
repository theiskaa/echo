import Foundation
import System

/// A running copy of Echo's hold on its folder where files arrive, for as long as it keeps it: every copy in this
/// account holds it alike, so one that launches throws away what arrived before it only when no other copy runs, and
/// never the visits, sessions or held drops of one that does.
public struct ArrivalsClaim: ~Copyable {
  // Only the person here may look in what is arriving.
  private static let ownerOnly = 0o700

  private let held: FileDescriptor?

  /// Claims the folder, made when it isn't there, and empties it first when no other copy of Echo holds it; on a disk
  /// that can't lock, it is emptied, as before there was a lock.
  ///
  /// - Parameter arrivals: Echo's own folder where files arrive.
  public init(_ arrivals: URL) {
    let manager = FileManager.default
    let attributes: [FileAttributeKey: Any] = [.posixPermissions: Self.ownerOnly]
    _ = try? manager.createDirectory(at: arrivals, withIntermediateDirectories: true, attributes: attributes)
    let path = FilePath(arrivals.path(percentEncoded: false))
    guard let held = try? FileDescriptor.open(path, .readOnly, options: [.directory, .closeOnExec]) else {
      try? manager.removeItem(at: arrivals)
      self.held = nil
      return
    }
    if flock(held.rawValue, LOCK_EX | LOCK_NB) == 0 || errno != EWOULDBLOCK {
      Self.empty(arrivals)
    }
    // Shared, as each copy holds it; it waits only while another copy launching empties the folder.
    flock(held.rawValue, LOCK_SH)
    self.held = held
  }

  deinit {
    try? held?.close()
  }

  private static func empty(_ folder: URL) {
    let manager = FileManager.default
    for item in (try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] {
      try? manager.removeItem(at: item)
    }
  }
}
