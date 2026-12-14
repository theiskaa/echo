import EchoFront
import EchoLink

extension EchoController {
  /// Stops letting a paired Mac in, and forgets it once it is paired neither way.
  ///
  /// - Parameter id: Its row.
  func forget(_ id: String) {
    guard let thisMac, let mac = macs.first(where: { $0.rowID == id }) else {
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

  /// Keeps the person's answer to whether a paired Mac may hear this one, telling its session if it is connected.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  func letHear(_ key: KeyHash, _ allows: Bool) {
    guard let thisMac else {
      return
    }
    let service = service
    let before = hearSaves
    // Unstructured: a click hands the service, or the store when not sharing, one short change, after the answers
    // given before it, so a later answer is always the one kept.
    hearSaves = Task {
      await before?.value
      do throws(LinkError) {
        if let service {
          try await service.letHear(key, allows)
        } else {
          try await thisMac.store.letHear(key, allows)
        }
      } catch {
        linkFailed(error)
      }
      await refreshMacs()
    }
  }

  /// Stops opening a paired Mac, and forgets it once it is paired neither way.
  ///
  /// - Parameter id: Its row.
  func forgetOpened(_ id: String) {
    guard let thisMac, let mac = macs.first(where: { $0.rowID == id }) else {
      return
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

  // A Mac no longer paired either way is forgotten, and so is the name and icon chosen for it.
  private func forgetLook(of mac: PairedMac) {
    guard !macs.contains(where: { $0.key == mac.key }) else {
      return
    }
    preferences.looks.forget(ListedMac.choiceID(key: mac.key), at: mac.address)
  }

  /// Looks for the other Macs once, as the panel opens (``MacSearch/look(as:)``).
  func lookForMacs() {
    guard let thisMac else {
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

  /// Reads the paired Macs again, adopts the names and icons they bring, and stops saying they must pair again
  /// once one has.
  func refreshMacs() async {
    guard let thisMac else {
      return
    }
    search.paired(await thisMac.store.macs)
    var looks = preferences.looks
    looks.adopt(directory.paired)
    // Set only when it changes: each set writes the user defaults.
    if looks != preferences.looks {
      preferences.looks = looks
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
