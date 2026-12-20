import Synchronization

/// The keys of the Macs that may connect to this one, as the paired list was last read or saved, asked without waiting:
/// the shared Mac's door asks it of every connection, and must not queue a paired Mac behind the list's Keychain reads
/// for a crowd of others. A change saved by another copy of Echo shows here once this copy reads the list again: a Mac
/// this says may connect is read again whole before it is let in, and so is a Mac about to be asked about.
///
/// A class, as the list replaces what it holds while the door reads it, and not an actor, as the door's question
/// can't wait.
public final class AllowedKeys: Sendable {
  private let keys = Mutex<Set<KeyHash>>([])

  init() {}

  /// Whether the Mac with this key may connect here.
  ///
  /// - Parameter key: Its key's hash.
  /// - Returns: Whether the list says so.
  public func contains(_ key: KeyHash) -> Bool {
    keys.withLock { $0.contains(key) }
  }

  /// Holds the keys a list allows in place of those before.
  ///
  /// - Parameter list: The paired Macs.
  func replace(with list: PairedMacs) {
    let allowed = list.macs
      .filter(\.mayConnectHere)
      .map(\.key)
    keys.withLock { $0 = Set(allowed) }
  }
}
