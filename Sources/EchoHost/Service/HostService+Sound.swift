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
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; a yes then changes nothing. The caller
  ///   says it, so it never outlives a later answer that was saved.
  public func letHear(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    defer {
      if !allows {
        hearNoes.end(key)
      }
    }
    if !allows {
      answerHearing(key, false)
    }
    try await store.letHear(key, allows)
    // A Mac let in once keeps no answer, and its session takes no yes; nor does one a later no came for meanwhile.
    answerHearing(key, allows && !hearNoes.holds(key))
  }

  /// Stops the Mac with this key hearing this one at once: the person here said no, and that holds before any save
  /// waits, even one for another Mac, for its session now and any it begins until the ``letHear(_:_:)`` saving that no
  /// ends.
  ///
  /// - Parameter key: Its key's hash.
  public func closeHearing(_ key: KeyHash) {
    hearNoes.begin(key)
    answerHearing(key, false)
  }

  /// The person here clicked Stop Sound: the Mac connected stops hearing this one, and hears it again only once it
  /// asks again.
  ///
  /// - Parameter key: The key of the Mac the person stopped, so a click that lands after another Mac came in stops
  ///   nothing.
  public func stopSound(_ key: KeyHash) {
    guard let current, current.key == key else {
      return
    }
    current.soundGrant.stop()
  }

  // The session's viewer asked to hear this Mac before the person here answered for it: they are asked now, while the
  // session runs and sharing is on, until they answer or the ask ends unanswered.
  func askToHear(_ asks: Bool, _ number: Int) {
    guard current?.number == number, state.viewer != nil else {
      return
    }
    // An ask that comes late, after the person answered in Settings, asks nothing.
    let asked = asks && ending[number] == nil && !sharingStops && current?.soundGrant.leave == nil
    state.askingToHear = asked ? number : nil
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
    state.askingToHear = nil
  }
}
