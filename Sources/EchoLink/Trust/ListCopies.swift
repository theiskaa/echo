/// The two copies of the signed list of paired Macs, the Keychain's and the file's, and the seal that signs them: how
/// a list is chosen from them, saved to both, and saved again where one is behind.
struct ListCopies: Sendable {
  let keeping: ListKeeping
  let file: ListFile?
  let seal: Seal

  /// The newest serial saved and what Echo goes by, chosen as ``ListChoice`` chooses: only while `repairing`, as only a
  /// copy of Echo holding the lock may write, a list newer than the serial raises it to its own, and a list a copy is
  /// behind on is saved again in both.
  ///
  /// - Parameters:
  ///   - repairing: Whether this read may write.
  ///   - found: Told the list chosen before a copy behind is saved again, so what goes by it, asked without waiting,
  ///     goes by it while the save runs too.
  /// - Returns: The serial, nil when it can't be read now, and what Echo goes by: a list at the serial it was saved
  ///   again under, else at the one it was read under.
  func read(
    repairing: Bool,
    found: (PairedMacs) -> Void = { _ in }
  ) -> (latest: UInt64?, start: ListChoice.Start) {
    let (latest, choice) = choose(recording: repairing)
    guard case .list(let macs, let read) = choice.start else {
      return (latest, choice.start)
    }
    found(macs)
    guard repairing, choice.behind else {
      return (latest, choice.start)
    }
    return (latest, .list(macs, serial: repair(macs, readAt: read) ?? read))
  }

  // The newest serial saved and the list Echo goes by. The serial is read before either copy, as a save records it
  // after both, so no copy is taken for older than it is.
  private func choose(recording: Bool) -> (latest: UInt64?, choice: ListChoice) {
    guard let latest = seal.latest else {
      return (nil, .unanswered)
    }
    let fromFile = file?.read(seal: seal, latest: latest)
    let kept = ListReading(keeping.read(), seal: seal, latest: latest)
    let choice = ListChoice(latest: latest, kept: kept, file: fromFile)
    // A list saved while its serial couldn't be kept raises the serial to its own.
    if recording, case .list(_, let serial) = choice.start, serial > latest {
      seal.record(serial)
    }
    return (latest, choice)
  }

  /// Saves `macs` in both copies, as the next list after the one read under `read`.
  ///
  /// - Parameters:
  ///   - macs: The list.
  ///   - read: The serial of the list it replaces.
  /// - Returns: The serial it was saved under.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when another copy of Echo saved since, or the list can't be signed or
  ///   kept; neither copy changes then.
  func save(_ macs: PairedMacs, after read: UInt64) throws(LinkError) -> UInt64 {
    try macs.save(to: keeping, copyingTo: file, seal: seal, after: read)
  }

  /// Saves `macs`, read under `read`, again in both copies, as one is behind, unless another copy of Echo saved since,
  /// which the next read repairs instead: that save may be a change `macs` lacks.
  ///
  /// - Parameters:
  ///   - macs: The list.
  ///   - read: Its serial.
  /// - Returns: The serial it was saved under; nil when it wasn't.
  private func repair(_ macs: PairedMacs, readAt read: UInt64) -> UInt64? {
    guard seal.latest == read else {
      return nil
    }
    do throws(LinkError) {
      return try save(macs, after: read)
    } catch {
      Log.trust.error("The paired list couldn't be saved again to both copies")
      return nil
    }
  }
}
