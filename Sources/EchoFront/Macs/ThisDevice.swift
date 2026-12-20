import EchoLink
import Foundation

/// This device's key and the Macs it is paired with, both in its keychain: the key is made there the first time, and
/// neither leaves the device.
package struct ThisDevice {
  /// Its certificate, over the key in its keychain.
  package let identity: Identity
  /// The Macs it is paired with.
  package let store: PairedMacsStore
  /// Whether its key was made anew where only Echo can reach it, in place of one Macs were paired with, so they must
  /// pair again (``PairAgain``).
  package let keyMoved: Bool

  /// This device with a certificate and paired Macs already made, as a test makes them.
  ///
  /// - Parameters:
  ///   - identity: Its certificate.
  ///   - store: Its paired Macs.
  ///   - keyMoved: Whether its key was made anew.
  package init(identity: Identity, store: PairedMacsStore, keyMoved: Bool = false) {
    self.identity = identity
    self.store = store
    self.keyMoved = keyMoved
  }

  /// Reads this device's key and paired Macs from its keychain, making the key the first time.
  ///
  /// - Parameters:
  ///   - name: The name its certificate carries.
  ///   - file: Where a copy of the paired list is kept for older builds of Echo, as on a Mac; nil for none.
  ///   - lock: The lock every copy of Echo takes to change the list, as on a Mac; none by default.
  /// - Returns: This device.
  /// - Throws: ``LinkError/identityUnavailable`` when the keychain can't give or keep the key.
  package static func keychain(
    name: String,
    file: URL? = nil,
    lock: ListLock = ListLock(nil)
  ) throws(LinkError) -> ThisDevice {
    try read(name: name, file: file, lock: lock, key: Identity.keychain(name:), keeping: .keychain())
  }

  // The same, with the key and the list's keeping given, as a test gives them.
  static func read(
    name: String,
    file: URL?,
    lock: ListLock,
    key: (String) throws(LinkError) -> (identity: Identity, moved: Bool),
    keeping: ListKeeping
  ) throws(LinkError) -> ThisDevice {
    let (identity, moved) = try key(name)
    let store = PairedMacsStore(keeping: keeping, seal: identity.seal, file: file, lock: lock)
    return ThisDevice(identity: identity, store: store, keyMoved: moved)
  }
}
