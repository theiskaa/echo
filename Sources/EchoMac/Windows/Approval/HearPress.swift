import EchoLink

/// What the person's answer to whether a paired Mac may hear this one does, wherever it is given: on the banner as the
/// Mac asks, and with Sound in Settings. No always goes at once. Yes goes at once only when the person pressed it with
/// their own click or key; otherwise, as for a press a Mac controlling this one posted, macOS confirms the owner first,
/// so no other Mac can let itself hear this one. A yes confirmed after a later answer for the Mac, from here or
/// elsewhere, or after it was forgotten or its question went, goes nowhere.
final class HearPress {
  private let echo: EchoController
  // macOS asking the owner to confirm a yes; a second press waits for that answer rather than asking again.
  private var confirming: Task<Void, Never>?

  init(echo: EchoController) {
    self.echo = echo
  }

  /// The person answered.
  ///
  /// - Parameters:
  ///   - key: The Mac's key's hash.
  ///   - name: Its name, as macOS's confirmation says it.
  ///   - allows: Whether it may hear this Mac.
  ///   - origin: Where the press came from, read while AppKit still handles it.
  ///   - stands: Whether what was answered still stands once macOS confirmed the owner, as the banner's question.
  func answer(
    _ key: KeyHash,
    name: String,
    allows: Bool,
    from origin: PressOrigin,
    stands: @escaping () -> Bool = { true }
  ) {
    guard allows else {
      stop()
      echo.send(.letHear(key, false))
      return
    }
    guard origin != .person else {
      echo.send(.letHear(key, true))
      return
    }
    guard confirming == nil else {
      return
    }
    let answers = echo.hearAnswers[key]
    // Unstructured: macOS's dialog, up until the owner answers; cancelled, which takes the dialog away, by a no.
    confirming = Task { [weak self] in
      let confirmed = await OwnerCheck.confirm(ApprovalWords.confirmHearing(ApprovalPresenter.shown(name)))
      guard let self, !Task.isCancelled else {
        return
      }
      self.confirming = nil
      if confirmed, self.echo.hearAnswers[key] == answers, stands() {
        self.echo.send(.letHear(key, true))
      }
    }
  }

  /// Takes away macOS's dialog, if it is up.
  func stop() {
    confirming?.cancel()
    confirming = nil
  }
}
