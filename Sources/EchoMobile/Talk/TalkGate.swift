/// Whether the person may talk to type now, and why not where it is worth saying. Pure.
nonisolated enum TalkGate: Equatable {
  /// They may.
  case open
  /// Keys don't go to the Mac now: the row says so itself.
  case shut
  /// The trackpad's lesson is on, whose card stands where the words would.
  case practising
  /// The Mac's field is a password field, which nothing said is typed into.
  case password
  /// iOS's own dictation hears the person.
  case dictating
  /// Something typed waits here: what is said would join it, or go before it.
  case unfinished

  /// Works it out.
  ///
  /// - Parameter input: The stage's input, as it stands.
  /// - Returns: Whether they may.
  @MainActor
  static func of(_ input: StageInput) -> TalkGate {
    guard input.controlling else {
      return .shut
    }
    guard !input.practising else {
      return .practising
    }
    guard !input.secret else {
      return .password
    }
    guard !input.listens else {
      return .dictating
    }
    return input.typed.drafts ? .unfinished : .open
  }
}
