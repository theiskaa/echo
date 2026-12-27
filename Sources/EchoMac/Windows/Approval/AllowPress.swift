import EchoLink

/// What a press on Allow does, wherever Allow shows: on the prompt, and on the sheet that pairs an iPhone or iPad.
/// One rule for both, ``AllowRule``. A press counts only for the request shown, once that has been up a moment. It
/// lets the Mac in at once only when the person pressed it themselves, with their own click or key, and made every
/// choice the same way; otherwise macOS confirms the owner first, and the Mac goes in only if the same request still
/// asks with the same choices.
final class AllowPress {
  private let echo: EchoController
  private let elapsed: () -> Duration
  private let confirm: (String) async -> Bool
  // Which request came up last, and when on ``elapsed``, for whether a press on Allow counts.
  private var shownAt: (id: String, at: Duration)?
  // Whether a choice beside Allow was changed other than by the person's own click or key, for the request shown.
  private var choicesElsewhere = false
  // macOS asking the owner to confirm an Allow; a second press waits for that answer rather than asking again.
  private var confirming: Task<Void, Never>?
  /// Whether the person here answered the request shown, for whether it ran out once it goes.
  private(set) var answered = false
  /// Whether that answer was Allow.
  private(set) var allowed = false

  /// Creates the rule's press, with no request shown.
  ///
  /// - Parameters:
  ///   - echo: The app's state, which a press answers through.
  ///   - elapsed: Reads the time gone by on the clock a request's time up is counted on.
  ///   - confirm: Asks macOS to confirm the owner, as ``LeavePress`` does; macOS's own dialog unless given.
  init(
    echo: EchoController,
    elapsed: @escaping () -> Duration = ContinuousClock.continuous.elapsed(),
    confirm: @escaping (String) async -> Bool = { await OwnerCheck.confirm($0) }
  ) {
    self.echo = echo
    self.elapsed = elapsed
    self.confirm = confirm
  }

  /// How long the request shown has been up.
  var upFor: Duration {
    shownAt.map { elapsed() - $0.at } ?? .zero
  }

  /// How long a request has been up here; no time when it isn't the one shown.
  ///
  /// - Parameter request: The request asked about.
  /// - Returns: The time since it came up.
  func upFor(_ request: PairingRequest) -> Duration {
    shownAt?.id == request.id ? upFor : .zero
  }

  /// A request shows. One that wasn't showing is seen before it can be allowed, also when it replaced another in the
  /// same place, and inherits nothing from the last.
  ///
  /// - Parameter request: The request shown.
  /// - Returns: Whether it came up just now.
  @discardableResult
  func shows(_ request: PairingRequest) -> Bool {
    guard shownAt?.id != request.id else {
      return false
    }
    shownAt = (request.id, elapsed())
    choicesElsewhere = false
    answered = false
    allowed = false
    stop()
    return true
  }

  /// A choice beside Allow changed.
  ///
  /// - Parameter origin: Where the press that changed it came from.
  func choiceChanged(by origin: PressOrigin) {
    choicesElsewhere = choicesElsewhere || origin != .person
  }

  /// Allow was pressed.
  ///
  /// - Parameters:
  ///   - request: The request it was pressed for.
  ///   - origin: Where the press came from, read while AppKit still handles it.
  func allow(_ request: PairingRequest, from origin: PressOrigin) {
    guard AllowRule.counts(id: request.id, shown: shownAt?.id, upFor: upFor) else {
      return
    }
    guard AllowRule.confirms(origin, choicesByPerson: !choicesElsewhere) else {
      send(request.id)
      return
    }
    confirm(request)
  }

  /// Don't Allow was pressed.
  ///
  /// - Parameter request: The request it was pressed for.
  func deny(_ request: PairingRequest) {
    answered = true
    echo.send(.decline(id: request.id))
  }

  /// Takes away macOS's dialog, if it is up: the request went, or another replaced it.
  func stop() {
    confirming?.cancel()
    confirming = nil
  }

  private func send(_ id: String) {
    answered = true
    allowed = true
    echo.send(.allow(id: id))
  }

  private func confirm(_ request: PairingRequest) {
    guard confirming == nil else {
      return
    }
    let id = request.id
    let asked = echo.prompt
    // Unstructured: macOS's dialog, up until the owner answers; cancelled, which takes the dialog away, when the
    // request goes or another replaces it.
    confirming = Task { [weak self, confirm] in
      let confirmed = await confirm(ApprovalPresenter.confirmation(request, choice: asked))
      guard let self, !Task.isCancelled else {
        return
      }
      self.confirming = nil
      let asking = self.echo.host.request?.id
      let choice = self.echo.prompt
      if confirmed, AllowRule.counts(id: id, asking: asking, choice: choice, confirmedFor: asked) {
        self.send(id)
      }
    }
  }
}
