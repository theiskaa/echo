import Foundation

/// An install a crash or a new copy that wouldn't stop left pending, undone: the copy before accepts a handoff by
/// retiring its install, and the new copy shares nothing until then, so one left pending was never taken over.
enum UpdateRecovery {
  /// Undoes an install a crash cut short, keeping the sharing its journal said for the copy put back; a journal that no
  /// longer describes the two copies is set aside with both kept. One another account began is left to Echo there, as
  /// the installed app is a whole copy either way. A live installer owns recovery while it holds
  /// the folder lock; after a crash, the next launch owns it.
  ///
  /// - Parameters:
  ///   - installed: The installed app.
  ///   - account: This account; the one Echo runs in unless given.
  ///   - keep: Keeps the person's sharing choice the copy before said as the install committed, for the copy that
  ///     opens next: called before an install that said one is undone.
  ///   - verify: Whether a copy is Echo, signed by us.
  /// - Returns: Whether the previous copy was put back, so the running replacement must reopen it.
  /// - Throws: ``UpdateFailure/busy`` while another install holds the folder lock, ``UpdateFailure/restore`` when a
  ///   copy fails its check or the two can't be told apart or swapped back.
  static func recover(
    at installed: URL,
    account: uid_t = geteuid(),
    keep: (Bool) -> Void,
    verify: (URL) async -> Bool
  ) async throws(UpdateFailure) -> Bool {
    let pending = UpdateFiles.pending(for: installed)
    guard FileManager.default.fileExists(atPath: pending.path) else { return false }
    guard !UpdateTransaction.isAnothers(at: installed, account: account) else {
      Log.updates.notice("An update another account began is unfinished, and is left to Echo there")
      return false
    }
    let lock = try FolderLock(for: installed)
    defer { lock.release() }
    // The installer that held the lock may have finished, and retired the journal, since the look above.
    guard FileManager.default.fileExists(atPath: pending.path) else { return false }
    guard let transaction = try UpdateTransaction.load(at: installed), try !transaction.wasReinstalled() else {
      // The installation and journal no longer describe a known pair, as after Echo was installed by hand: both
      // copies are kept, whoever signed the one installed.
      _ = try UpdateTransaction.setAside(at: installed)
      return false
    }
    guard await verify(installed), await verify(transaction.backup) else { throw .restore }
    let restored = try transaction.restore()
    if let sharing = transaction.sharing {
      keep(sharing.chosen)
    }
    await transaction.retire()
    return restored
  }
}
