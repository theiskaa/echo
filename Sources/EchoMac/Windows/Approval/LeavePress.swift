import EchoLink

/// What the person's answer to whether a paired device may control this Mac, hear it, or unlock it from its lock
/// screen, does, wherever it is given: on the banner as the device asks, and on its card in Settings. No always goes at
/// once. Yes goes at once only when the person pressed it with their own click or key; otherwise, as for a press a
/// script, an accessibility action or a device controlling this Mac made, macOS confirms the owner first, so nothing
/// but the person here lets a device control or hear this Mac or gives it the lock screen. A yes confirmed after a
/// later answer for that device, from here or elsewhere, or after it was forgotten or its question went, goes nowhere.
final class LeavePress {
  /// What the device is let do.
  enum Leave {
    /// Control this Mac.
    case control
    /// Hear this Mac.
    case hear
    /// Unlock this Mac from its lock screen.
    case unlock
  }

  private let leave: Leave
  private let echo: EchoController
  private let confirm: (String) async -> Bool
  // macOS asking the owner to confirm a yes, and the device it is for; a second press waits for that answer rather
  // than asking again.
  private var confirming: (key: KeyHash, dialog: Task<Void, Never>)?

  /// Creates the press.
  ///
  /// - Parameters:
  ///   - leave: What the device is let do.
  ///   - echo: The app's state, which an answer goes through.
  ///   - confirm: Asks macOS to confirm the owner, ending the sentence "Echo is trying to …"; macOS's own dialog
  ///     unless given.
  init(
    _ leave: Leave,
    echo: EchoController,
    confirm: @escaping (String) async -> Bool = { await OwnerCheck.confirm($0) }
  ) {
    self.leave = leave
    self.echo = echo
    self.confirm = confirm
  }

  /// The person answered.
  ///
  /// - Parameters:
  ///   - key: The device's key's hash.
  ///   - name: Its name, as macOS's confirmation says it.
  ///   - allows: Whether it is let.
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
      if confirming?.key == key {
        stop()
      }
      send(key, false)
      return
    }
    guard origin != .person else {
      send(key, true)
      return
    }
    guard confirming == nil else {
      return
    }
    let answersThen = answers(for: key)
    let sentence = sentence(ApprovalPresenter.shown(name))
    // Unstructured: macOS's dialog, up until the owner answers; cancelled, which takes the dialog away, by a no.
    let dialog = Task { [weak self, confirm] in
      let confirmed = await confirm(sentence)
      guard let self, !Task.isCancelled else {
        return
      }
      self.confirming = nil
      if Self.grants(confirmed: confirmed, answersThen: answersThen, answersNow: self.answers(for: key)), stands() {
        self.send(key, true)
      }
    }
    confirming = (key, dialog)
  }

  /// Whether a press elsewhere lets the device once macOS's dialog is answered: only on the owner's yes, and only if
  /// no answer for that device came while it was up, which the owner chose later.
  ///
  /// - Parameters:
  ///   - confirmed: Whether the owner confirmed.
  ///   - answersThen: How many answers that device had as the dialog went up.
  ///   - answersNow: How many it has now.
  /// - Returns: Whether the device is let.
  nonisolated static func grants(confirmed: Bool, answersThen: Int?, answersNow: Int?) -> Bool {
    confirmed && answersThen == answersNow
  }

  /// Takes away macOS's dialog, if it is up.
  func stop() {
    confirming?.dialog.cancel()
    confirming = nil
  }

  private func send(_ key: KeyHash, _ allows: Bool) {
    switch leave {
    case .control: echo.send(.letControl(key, allows))
    case .hear: echo.send(.letHear(key, allows))
    case .unlock: echo.send(.letUnlock(key, allows))
    }
  }

  private func answers(for key: KeyHash) -> Int? {
    switch leave {
    case .control: echo.controlAnswers[key]
    case .hear: echo.hearAnswers[key]
    case .unlock: echo.unlockAnswers[key]
    }
  }

  private func sentence(_ name: String) -> String {
    switch leave {
    case .control: ApprovalWords.confirmControlling(name)
    case .hear: ApprovalWords.confirmHearing(name)
    case .unlock: ApprovalWords.confirmUnlocking(name)
    }
  }
}
