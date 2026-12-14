import EchoLink
import EchoWire

extension HostService {
  /// The person here answered whether the Mac with this key may hear this one: kept with its paired record, and, if
  /// it is connected now, true of its session from now on. A no stops what it hears at once, before the list is
  /// saved; a yes counts only once it is saved, and only for a Mac paired to connect here. Only the person here
  /// answers; nothing a viewer sends does.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; a yes then changes nothing.
  public func letHear(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    if !allows {
      answerHearing(key, false)
    }
    do {
      try await store.letHear(key, allows)
    } catch {
      state.problem = error
      throw error
    }
    // Only a Mac paired to connect here keeps an answer: one let in once never hears this Mac.
    guard await store.mac(with: key)?.mayHear == allows else {
      return
    }
    answerHearing(key, allows)
  }

  /// The person here clicked Stop Sound: the Mac connected stops hearing this one, and hears it again only once it
  /// asks again.
  public func stopSound() {
    current?.soundGrant.stop()
  }

  // The session's viewer asked to hear this Mac before the person here answered for it: they are asked now, while the
  // session runs and sharing is on, until they answer or the ask ends unanswered.
  func askToHear(_ asks: Bool, _ number: Int) {
    guard current?.number == number, state.viewer != nil else {
      return
    }
    state.askingToHear = asks && ending[number] == nil && !sharingStops
  }

  // The session's viewer started or stopped hearing this Mac: the menu bar says so while it does.
  func hears(_ on: Bool, _ number: Int) {
    guard current?.number == number, state.viewer != nil else {
      return
    }
    state.viewerHears = on
  }

  private func answerHearing(_ key: KeyHash, _ allows: Bool) {
    guard let current, current.key == key else {
      return
    }
    current.soundGrant.answer(allows)
    state.askingToHear = false
  }
}
