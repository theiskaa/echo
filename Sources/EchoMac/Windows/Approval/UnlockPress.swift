import EchoLink

/// What the person's answer to whether a paired device may unlock this Mac from its lock screen does, with Unlock in
/// Settings. Off goes at once. On goes at once only when the person pressed it with their own click or key; otherwise,
/// as for a press a script, an accessibility action or a device controlling this Mac made, macOS confirms the owner
/// first, so nothing but the person here gives a device the lock screen. An on confirmed after a later answer for that
/// device, or after it was forgotten, goes nowhere.
final class UnlockPress {
  private let echo: EchoController
  private let confirm: (String) async -> Bool
  // macOS asking the owner to confirm an on; a second press waits for that answer rather than asking again.
  private var confirming: Task<Void, Never>?

  /// Creates the press.
  ///
  /// - Parameters:
  ///   - echo: The app's state, which an answer goes through.
  ///   - confirm: Asks macOS to confirm the owner, ending the sentence "Echo is trying to …"; macOS's own dialog
  ///     unless given.
  init(echo: EchoController, confirm: @escaping (String) async -> Bool = { await OwnerCheck.confirm($0) }) {
    self.echo = echo
    self.confirm = confirm
  }

  /// The person answered.
  ///
  /// - Parameters:
  ///   - key: The device's key's hash.
  ///   - name: Its name, as macOS's confirmation says it.
  ///   - allows: Whether it may unlock this Mac.
  ///   - origin: Where the press came from, read while AppKit still handles it.
  func answer(_ key: KeyHash, name: String, allows: Bool, from origin: PressOrigin) {
    guard allows else {
      stop()
      echo.send(.letUnlock(key, false))
      return
    }
    guard origin != .person else {
      echo.send(.letUnlock(key, true))
      return
    }
    guard confirming == nil else {
      return
    }
    let answers = echo.unlockAnswers[key]
    // Unstructured: macOS's dialog, up until the owner answers; cancelled, which takes the dialog away, by an off.
    confirming = Task { [weak self, confirm] in
      let confirmed = await confirm(ApprovalWords.confirmUnlocking(ApprovalPresenter.shown(name)))
      guard let self, !Task.isCancelled else {
        return
      }
      self.confirming = nil
      if Self.grants(confirmed: confirmed, answersThen: answers, answersNow: self.echo.unlockAnswers[key]) {
        self.echo.send(.letUnlock(key, true))
      }
    }
  }

  /// Whether a press elsewhere turns Unlock on once macOS's dialog is answered: only on the owner's yes, and only if no
  /// answer for that device came while it was up, which the owner chose later.
  ///
  /// - Parameters:
  ///   - confirmed: Whether the owner confirmed.
  ///   - answersThen: How many answers that device had as the dialog went up.
  ///   - answersNow: How many it has now.
  /// - Returns: Whether Unlock goes on.
  nonisolated static func grants(confirmed: Bool, answersThen: Int?, answersNow: Int?) -> Bool {
    confirmed && answersThen == answersNow
  }

  /// Takes away macOS's dialog, if it is up.
  func stop() {
    confirming?.cancel()
    confirming = nil
  }
}
