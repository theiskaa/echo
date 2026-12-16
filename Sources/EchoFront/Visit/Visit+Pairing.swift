import EchoLink

/// Pairing in a visit: the code both people compare, and pairing again with a Mac that answered with another key.
extension Visit {
  // A visit left behind, such as one just switched from, is answered no at once: its question never takes the place of
  // the one the window shows.
  func confirm(_ serial: Int, _ code: PairingCode) async -> Bool {
    guard state.isCurrent(serial) else {
      return false
    }
    return await question.ask(code)
  }

  // The person said the code shown matches: its question is answered, or will be as it is asked, and the window shows
  // them matched while the other Mac lets this one in.
  func codesMatch() {
    guard case .waiting(let code?, matched: false) = state.phase, state.codesMatched() else {
      return
    }
    question.agree(to: code)
    redraw()
  }

  // The person here said the codes differ. The connection is let go at once, as for a request withdrawn, so the prompt
  // there goes now rather than waiting out its time; a no alone would leave the link to the other Mac to end.
  func codesDiffer() {
    guard state.codesDiffer() else {
      return
    }
    // Cancelled before the no is given, so the session sees it ended here.
    sessions?.cancel()
    sessions = nil
    question.answer(false)
    end(.codesDiffer)
  }

  // Forgets the key this device pins at that address, and only that one, then opens it with no key to expect, so it
  // asks and both people compare a code: the code is the guard against a Mac that isn't the one paired. A code
  // scanned for the visit is gone by then, as the visit ended, so it never pairs in the comparison's place. The key
  // the visit expected may be a paired Mac's at another address, found here by its name, and that pairing stays.
  func pairAgain() {
    guard let visit = state.pairsAgain else {
      return
    }
    pairingAgain += 1
    // Unstructured: one short change to the paired Macs, then the new visit; acts only while this visit is still the
    // one shown, and Echo isn't closing.
    Task { [weak self, store = front.store] in
      defer { self?.pairingAgain -= 1 }
      do throws(LinkError) {
        if let key = await store.key(at: visit.address) {
          try await store.stopOpening(key)
        }
      } catch {
        self?.pairAgainFailed(error, from: visit.serial)
        return
      }
      self?.pairAgain(from: visit.serial)
    }
  }

  private func pairAgain(from serial: Int) {
    // The list changed even when the window has closed meanwhile.
    front.changed()
    guard !isClosing, state.pairAgain(from: serial) else {
      return
    }
    visiting = state.visiting
    renewFilesAndInput()
    beginPicture()
    redraw()
    start()
  }

  private func pairAgainFailed(_ error: LinkError, from serial: Int) {
    guard state.pairAgainFailed(error.description, from: serial) else {
      return
    }
    redraw()
  }
}
