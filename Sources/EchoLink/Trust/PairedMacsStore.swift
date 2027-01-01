import EchoWire
import Foundation

/// The paired Macs, kept signed in the Keychain, with a copy in a file for older builds of Echo. Every change replaces
/// the list whole before it is seen, and is made holding a lock every copy of Echo running as this person takes, on the
/// newest saved list, so a change another copy saved, as during Reopen, is never written over. An older build, which
/// takes no lock, can still save at the same moment as this one; of two saves under one serial, the file's stands.
public actor PairedMacsStore {
  private let copies: ListCopies
  private let lock: ListLock
  private var list: PairedMacs {
    didSet { allowedHere.replace(with: list) }
  }
  // The serial `list` was read or saved under, to tell when another copy of Echo has saved since; nil while the
  // Keychain can't say.
  private var serial: UInt64?
  /// Why the saved list was given up at launch, so the person pairs again; nil when it was read or none was saved.
  public nonisolated let loss: ListLoss?
  /// The keys of the Macs that may connect here, as the list was last read or saved, asked without waiting.
  public nonisolated let allowedHere = AllowedKeys()
  // Whether the lost list is still what the copies hold, as no list was saved since.
  private var lossStands: Bool
  // Where the store runs (``unownedExecutor``): every read and save of the list waits on the Keychain, which answers
  // by a call to another process, and must hold none of the threads every task shares while it does.
  nonisolated let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.paired-list", qos: .userInitiated)

  /// Reads the list: the newer of the Keychain's and the file's copies that this Mac signed and that is no older than
  /// the newest it saved, which both copies then hold. One gone or untrusted in both, though a list was saved, is
  /// lost: Echo starts with no Macs and says so at each launch, leaving the copies as they are until the first change
  /// is saved. While the Keychain can't say what it holds, Echo goes by no Macs and saves nothing until it can.
  ///
  /// - Parameters:
  ///   - keeping: Where the list is kept.
  ///   - seal: Signs and checks the list.
  ///   - file: Where a copy is kept for older builds of Echo, which read only the file; nil for none.
  ///   - lock: The lock every copy of Echo takes to change the list.
  public init(keeping: ListKeeping, seal: Seal, file: URL? = nil, lock: ListLock) {
    let copies = ListCopies(keeping: keeping, file: file.map(ListFile.init), seal: seal)
    self.copies = copies
    self.lock = lock
    // A copy behind is repaired only holding the lock; one another copy of Echo holds now is left for the next launch.
    let (latest, start) = lock.holdingIfFree { held in copies.read(repairing: held) }
    // A loss found at launch is the one said, which stands until a list is saved.
    let standing = ListStanding(start: start, latest: latest, lossStands: true)
    list = standing.list
    serial = standing.serial
    if case .lost(let reason) = start {
      loss = reason
      Log.trust.error("The saved paired list was lost: \(String(describing: reason), privacy: .public)")
    } else {
      loss = nil
    }
    lossStands = loss != nil
    allowedHere.replace(with: list)
  }

  /// Saves an empty list in place of a lost one once the person has heard, so later launches stop saying it. Does
  /// nothing once a list was saved since, by this copy of Echo or another: the list is read whole first, as one saved
  /// by a copy whose serial couldn't be recorded, or the lost one put back, would be found only so.
  public func acceptLoss() async {
    await lock.holding { held in
      guard held, lossStands, reread(saving: true, whole: true), lossStands, let serial else {
        return
      }
      do throws(LinkError) {
        self.serial = try copies.save(PairedMacs(), after: serial)
        lossStands = false
      } catch {
        Log.trust.error("The lost paired list couldn't be let go")
      }
    }
  }

  /// The Macs, in the order they were paired.
  public var macs: [PairedMac] {
    get async {
      await refresh()
      return list.macs
    }
  }

  /// The paired Macs, or nil while the list can't be read, as when the Keychain can't say which list is the newest, or
  /// while a list lost at launch hasn't been let go: an empty list is one known to hold no Mac.
  public var knownMacs: [PairedMac]? {
    get async {
      await refresh()
      // A serial that couldn't be said, or a newer list that couldn't be trusted, leaves none confirmed.
      return serial == nil || lossStands ? nil : list.macs
    }
  }

  /// The Mac with this key, if it is paired.
  ///
  /// - Parameter key: A key's hash from a connection.
  /// - Returns: The Mac, or nil.
  public func mac(with key: KeyHash) async -> PairedMac? {
    await refresh()
    return list.mac(with: key)
  }

  /// The Mac with this key, if it is paired, as the saved list says now: read again whole, whatever the newest serial
  /// says, as a save whose serial couldn't be recorded leaves it as it was. What letting a Mac in asks, as the list
  /// another copy of Echo saved, such as one that took a Mac's leave back, must hold here at once.
  ///
  /// - Parameter key: A key's hash from a connection.
  /// - Returns: The Mac, or nil, as for any Mac while the list can't be read.
  public func confirmed(_ key: KeyHash) async -> PairedMac? {
    await lock.holding { held in _ = reread(saving: held, whole: true) }
    return list.mac(with: key)
  }

  /// The Mac of another key that this one opens where a scanned invite says its Mac is.
  ///
  /// - Parameter invite: The invite scanned.
  /// - Returns: The Mac whose place it would take, or nil.
  public func other(at invite: Invite) async -> PairedMac? {
    await refresh()
    return list.other(at: invite)
  }

  /// The key paired last at this address, however it is written, if any.
  ///
  /// - Parameter address: The host name or address a viewer dialled.
  /// - Returns: The key, or nil.
  public func key(at address: String) async -> KeyHash? {
    await refresh()
    return list.macs
      .last { $0.address.map { TailnetRoute.isSame($0, address) } == true }?
      .key
  }

  /// The routes into the tailnet kept with the Mac a dial expects: the one with `key`, else the one paired last at
  /// `address`.
  ///
  /// - Parameters:
  ///   - address: The host name or address a viewer dials.
  ///   - key: The key's hash the dial expects; nil to go by the address.
  /// - Returns: Its routes; none for a Mac that isn't paired.
  public func routes(at address: String, key: KeyHash?) async -> [TailnetRoute] {
    let pinned = if let key { key } else { await self.key(at: address) }
    guard let pinned else {
      return []
    }
    return await mac(with: pinned)?.routes ?? []
  }

  /// Adds or updates a Mac and saves the list, only if `stands` still says yes as it is saved: asked holding the lock,
  /// with no wait between it and the save, so whatever it answers to, such as a Forget here that began since, is
  /// either seen or comes after the save.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - stands: Whether it may still be saved.
  /// - Returns: Whether it was, or was already listed so; false when `stands` said no, and nothing changed.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func remember(_ mac: PairedMac, while stands: @Sendable () -> Bool) async throws(LinkError) -> Bool {
    try await change(while: { _ in stands() }, { $0.remember(mac) })
  }

  /// Adds or updates a Mac as a link to it gets in, and saves the list. A Mac this one opened when the link began is
  /// saved only while this one still opens it, as the list is saved: a Forget made while the link was getting in
  /// stands, and the Mac is never put back.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - opened: Whether this Mac opened it as paired when the link began.
  /// - Returns: Whether it was, or was already listed so; false when it was forgotten since, and nothing changed.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func remember(_ mac: PairedMac, openedBefore opened: Bool) async throws(LinkError) -> Bool {
    try await change(
      while: { !opened || $0.mac(with: mac.key)?.address != nil },
      { $0.remember(mac) }
    )
  }

  /// The Mac with this key may no longer open this one without asking; saves the list.
  ///
  /// - Parameter key: Its key's hash.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func stopAllowing(_ key: KeyHash) async throws(LinkError) {
    try await change { $0.stopAllowing(key) }
  }

  /// The person here chose whether the Mac with this key may control this Mac, or only watch it; saves the list.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func letControl(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    try await change { $0.letControl(key, allows) }
  }

  /// The person here answered whether the Mac with this key may hear this Mac; saves the list.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func letHear(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    try await change { $0.letHear(key, allows) }
  }

  /// The person here chose whether the Mac with this key may unlock this Mac from its lock screen; saves the list.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func letUnlock(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    try await change { $0.letUnlock(key, allows) }
  }

  /// This Mac no longer opens the Mac with this key as paired; saves the list.
  ///
  /// - Parameter key: Its key's hash.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func stopOpening(_ key: KeyHash) async throws(LinkError) {
    try await change { $0.stopOpening(key) }
  }

  /// The Mac with this key said these are its routes now; saves the list only when they changed.
  ///
  /// - Parameters:
  ///   - routes: Its routes; none clears them.
  ///   - key: Its key's hash.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func keepRoutes(_ routes: [TailnetRoute], for key: KeyHash) async throws(LinkError) {
    try await change { $0.keepRoutes(routes, for: key) }
  }

  /// The Mac with this key goes by the name and is the kind of device its hello here said, as one renamed in Echo
  /// there says when it comes back; saves the list. A Mac no longer paired stays unpaired.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - hello: What it said.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  public func heard(_ key: KeyHash, _ hello: Hello) async throws(LinkError) {
    try await change { $0.heard(key, hello) }
  }

  // Every connection remembers the Mac it reached: only a change is signed and saved, on the list as last saved, read
  // whole, and only holding the lock. Read whole, as a save by another copy whose serial couldn't be recorded leaves
  // the serial as it was: a change made on the list from before would put back what that save took away. A save whose
  // own serial couldn't be recorded is the list here, with its serial unconfirmed until the next read, as for a list
  // the Keychain couldn't confirm.
  @discardableResult
  private func change(
    while stands: (PairedMacs) -> Bool = { _ in true },
    _ apply: (inout PairedMacs) -> Void
  ) async throws(LinkError) -> Bool {
    try await lock.holding { held throws(LinkError) in
      guard held, reread(saving: true, whole: true), let serial else {
        throw .pairedMacsUnsaved
      }
      guard stands(list) else {
        return false
      }
      var next = list
      apply(&next)
      guard next != list else {
        return true
      }
      let saved = try copies.save(next, after: serial)
      self.serial = copies.seal.latest == saved ? saved : nil
      list = next
      lossStands = false
      return true
    }
  }

  // Reads the list again when another copy of Echo saved it since this one last read or saved, holding the lock only
  // then. With no serial confirmed it is always read again, so a list kept from before an unconfirmed save never
  // outlives a counter that can't be read: nil is never the same serial as nil.
  private func refresh() async {
    if let serial, copies.seal.latest == serial {
      return
    }
    await lock.holding { held in _ = reread(saving: held) }
  }

  // The same, for a caller in the lock: whether `list` is the newest saved, so a change may be saved on it, a copy
  // behind repaired only while `saving`, and read whole even at the serial last read when said. A serial that can't be
  // read now says no, as does a newer list that can't be trusted, and either leaves none in memory until a read can
  // say again: a list kept from before could hold a Mac another copy of Echo has taken back since.
  private func reread(saving: Bool, whole: Bool = false) -> Bool {
    guard let latest = copies.seal.latest else {
      list = PairedMacs()
      serial = nil
      return false
    }
    guard whole || latest != serial else {
      return true
    }
    // A list found is gone by at once, as before a copy behind is saved again: the door asks `allowedHere` without
    // waiting for the save.
    let start = copies.read(repairing: saving) { list = $0 }
      .start
    let standing = ListStanding(start: start, latest: latest, lossStands: lossStands)
    switch start {
    case .list:
      lossStands = false
    case .lost where !lossStands && serial != nil:
      Log.trust.error("The newest paired list couldn't be trusted")
    case .empty, .unconfirmed, .lost:
      break
    }
    list = standing.list
    serial = standing.serial
    return standing.isNewest
  }
}
