import EchoFront
import EchoHost
import EchoLink

extension EchoController {
  /// The paired Macs once read, or nil while they are being read or can't be: none known is not none paired.
  var knownMacs: [PairedMac]? {
    macsKnown == true ? macs : nil
  }

  /// The paired Macs as the person answered for them, an answer still being saved too, so the next click on a switch
  /// turns round what it shows.
  var answeredMacs: [PairedMac] {
    answersSaving.reduce(into: PairedMacs(macs)) { macs, change in change(&macs) }
      .macs
  }

  /// Stops letting a paired Mac in, and forgets it once it is paired neither way.
  ///
  /// - Parameter id: Its row.
  func forget(_ id: String) {
    guard let thisMac, let mac = macs.mac(row: id) else {
      return
    }
    let service = service
    // Unstructured: a click hands the service, or the store when not sharing, one short change.
    Task {
      do throws(LinkError) {
        if let service {
          try await service.stopAllowing(mac.key)
        } else {
          try await thisMac.store.stopAllowing(mac.key)
        }
      } catch {
        linkFailed(error)
      }
      await refreshMacs()
      forgetLook(of: mac)
    }
  }

  /// Keeps the person's choice of whether a paired device may control this Mac, or only watch it, telling its session
  /// if it is connected.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  func letControl(_ key: KeyHash, _ allows: Bool) {
    saveLeave(
      closing: allows ? nil : { await $0.closeControl(key) },
      with: { service throws(LinkError) in try await service.letControl(key, allows) },
      or: { store throws(LinkError) in try await store.letControl(key, allows) },
      showing: { $0.letControl(key, allows) }
    )
  }

  /// Keeps the person's answer to whether a paired Mac may hear this one, telling its session if it is connected.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  func letHear(_ key: KeyHash, _ allows: Bool) {
    saveLeave(
      closing: allows ? nil : { await $0.closeHearing(key) },
      with: { service throws(LinkError) in try await service.letHear(key, allows) },
      or: { store throws(LinkError) in try await store.letHear(key, allows) },
      showing: { $0.letHear(key, allows) }
    )
  }

  /// Keeps the person's choice of whether a paired device may unlock this Mac from its lock screen, telling its
  /// session if it is connected.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  func letUnlock(_ key: KeyHash, _ allows: Bool) {
    saveLeave(
      closing: allows ? nil : { await $0.closeUnlock(key) },
      with: { service throws(LinkError) in try await service.letUnlock(key, allows) },
      or: { store throws(LinkError) in try await store.letUnlock(key, allows) },
      showing: { $0.letUnlock(key, allows) }
    )
  }

  // Saves an answer with the service, or with the store when not sharing; a no is told to the service at once, by
  // `closing`. Until it is saved, `change` shows it over what is.
  private func saveLeave(
    closing: ((HostService) async -> Void)?,
    with save: @escaping (HostService) async throws(LinkError) -> Void,
    or keep: @escaping (PairedMacsStore) async throws(LinkError) -> Void,
    showing change: @escaping (inout PairedMacs) -> Void
  ) {
    guard let thisMac else {
      return
    }
    answersSaving.append(change)
    let before = leaveSaves
    var closed: Task<Void, Never>?
    if let closing, let service {
      // Unstructured: a no holds for that Mac's session now, not after the saves queued before it, which may be for
      // another Mac and wait on storage; its save waits for it, so the service always hears the no first.
      closed = Task { await closing(service) }
    }
    // Unstructured: a click hands the service, or the store when not sharing, one short change, after the answers
    // given before it, so a later answer is always the one kept. The service is the one sharing as its turn comes, so
    // one that took over meanwhile is the one told.
    leaveSaves = Task { [closed] in
      await closed?.value
      await before?.value
      do throws(LinkError) {
        if let service {
          try await save(service)
        } else {
          try await keep(thisMac.store)
        }
      } catch {
        linkFailed(error)
      }
      await refreshMacs()
      // The oldest is this one, as they are saved in turn.
      answersSaving.removeFirst()
    }
  }

  /// Stops opening a paired Mac, and forgets it once it is paired neither way. The visit to it, if one shows, is left
  /// first, so neither a reconnect nor the button of a visit that ended brings back the Mac just forgotten.
  ///
  /// - Parameter id: Its row.
  func forgetOpened(_ id: String) {
    guard let thisMac, let mac = macs.mac(row: id) else {
      return
    }
    if visits(row: id) {
      viewer?.visit.send(.leave)
    }
    // Unstructured: a click hands the store one short change.
    Task {
      do throws(LinkError) {
        try await thisMac.store.stopOpening(mac.key)
      } catch {
        linkFailed(error)
      }
      await refreshMacs()
      forgetLook(of: mac)
    }
  }

  /// Whether the visit shown, one that ended too, is to the paired Mac on `row`, found by its key wherever a look
  /// found it.
  ///
  /// - Parameter id: Its row.
  /// - Returns: Whether it is.
  func visits(row id: String) -> Bool {
    let mac = macs.mac(row: id)
    let listed = directory.listed.first { $0.pairedKey != nil && $0.pairedKey == mac?.key }
    guard let listed else {
      return false
    }
    return viewer?.visit.shown?.visits(listed) == true
  }

  /// Whether a visit to the paired Mac on `row` is under way, which stopping to open it ends.
  ///
  /// - Parameter id: Its row.
  /// - Returns: Whether it is.
  func leaves(row id: String) -> Bool {
    // The visit first: finding the row's Mac lists them all, and Settings asks for each paired Mac as it draws.
    viewer?.visit.shown?.ended == false && visits(row: id)
  }

  /// Keeps the name and icon chosen for another Mac, but for one forgotten while they were being changed, whose name
  /// and icon went with it.
  ///
  /// - Parameters:
  ///   - look: The name and icon.
  ///   - id: The Mac, by its ``ListedMac/choiceID``.
  func keepLook(_ look: MacLook, for id: String) {
    if let knownMacs, ListedMac.isKeyed(id), knownMacs.mac(choiceID: id) == nil {
      return
    }
    preferences.looks.keep(look, for: id)
  }

  // A Mac no longer paired either way is forgotten with all that is kept for it: a Mac keeps nothing for another but
  // what every front end does.
  private func forgetLook(of mac: PairedMac) {
    if ForgetRule.isGone(mac, from: macs) {
      preferences.shared.forget(mac)
    }
  }

  /// Looks for the other Macs once (``MacSearch/look(as:)``), as the panel opens or the main window comes on screen.
  /// The first look brings up macOS's Local Network question, so none starts before the introduction's last page,
  /// which says why, and on that page only one asked for does.
  ///
  /// - Parameter asked: Whether the person or that page asked for it.
  func lookForMacs(asked: Bool = false) {
    let introduction = preferences.shared.introduction
    guard let thisMac, introduction.mayLook, asked || introduction.isOver else {
      return
    }
    search.look(as: thisMac.identity)
  }

  /// Opens the Mac at `address` on the main window's card.
  ///
  /// - Parameter address: Its address, as the Mac list has it.
  func open(_ address: String) {
    guard !isClosed else { return }
    let dial = directory.opening(address)
    viewer?.visit.connect(to: address, called: dial.name, expecting: dial.expecting)
  }

  /// Reads the paired Macs once more while they aren't known, as when a read failed: what a newer version's offer asks
  /// before it warns which Macs need it too.
  func readMacsIfUnknown() {
    guard thisMac != nil, macsKnown != true else {
      return
    }
    // Unstructured: one read, whose answer the warning shows as it comes.
    Task { await refreshMacs() }
  }

  /// Reads the paired Macs again, adopts the names and icons they bring, and stops saying they must pair again
  /// once one has. The first read says whether this Mac is new to Echo, which the introduction waits for, and the first
  /// list that can be read whether something was paired from its last page before Echo last quit, which leaves nothing
  /// to do there. A later list with more paired while the welcome shows ends the introduction, as Echo was set up
  /// without it.
  func refreshMacs() async {
    guard let thisMac else {
      return
    }
    let known = await thisMac.store.knownMacs
    macsKnown = known != nil
    let paired = known ?? []
    // Against the last list that could be read: one that can't be says nothing of what is paired.
    let isFirst = pairedCount == nil
    let pairedMore = paired.count > (pairedCount ?? 0)
    pairedCount = known?.count ?? pairedCount
    if let looks = search.read(paired: paired, looks: preferences.looks) {
      preferences.looks = looks
    }
    if let visit = viewer?.visit {
      search.reached(by: visit)
    }
    // Only the first time: each set writes the user defaults.
    if preferences.shared.introduction.standing == .reading {
      preferences.shared.introduction.resolve(paired: known.map { !$0.isEmpty })
    } else if pairedMore, preferences.shared.introduction.step == (isFirst ? .add : .welcome) {
      preferences.shared.introduction.finish()
    }
    if isFirst, !paired.isEmpty, preferences.shareThisMac, !preferences.hasShared {
      // Shared before by an Echo that didn't keep that it was, so no page of the introduction holds it up.
      preferences.hasShared = true
      resumeSharing()
    }
    let owed = PairAgain.stays(preferences.pairAgain, paired: macs.count)
    // Set only when it changes: each set writes the user defaults.
    if owed != preferences.pairAgain {
      preferences.pairAgain = owed
    }
    let lost = PairAgain.stays(preferences.listLost, paired: macs.count)
    // Set only when it changes: each set writes the user defaults.
    if lost != preferences.listLost {
      preferences.listLost = lost
    }
  }
}
