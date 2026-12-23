import Foundation

/// Where the signed list of paired Macs is kept: a Keychain item beside its serial, which an uninstaller that moves
/// Echo's files away never reaches.
public struct ListKeeping: Sendable {
  /// What is kept now.
  let read: @Sendable () -> KeychainRead
  /// Keeps new bytes in place of the old; throws ``LinkError/pairedMacsUnsaved`` when they can't be kept.
  let write: @Sendable (Data) throws(LinkError) -> Void

  /// Creates a place from how it is read and written.
  ///
  /// - Parameters:
  ///   - read: What is kept now.
  ///   - write: Keeps new bytes in place of the old; throws ``LinkError/pairedMacsUnsaved`` when they can't be kept.
  package init(
    read: @escaping @Sendable () -> KeychainRead,
    write: @escaping @Sendable (Data) throws(LinkError) -> Void
  ) {
    self.read = read
    self.write = write
  }
}
