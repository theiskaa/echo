import EchoLink

extension Chosen {
  /// The choice as a visit goes on. While it is the Mac visited, as the visit last knew it, it takes what the visit
  /// knows that Mac by now: its key once a Mac paired in the visit let this device in, no longer its address, and its
  /// address again once Pair Again forgot the key its row was chosen by. Any other choice stays the person's.
  ///
  /// - Parameters:
  ///   - known: The visited Mac's ``ListedMac/choiceID`` as last seen; nil while there was no visit.
  ///   - now: Its ``ListedMac/choiceID`` now.
  /// - Returns: The choice.
  package func following(_ known: String?, to now: String) -> Chosen {
    guard let known, self == .mac(choiceID: known) else {
      return self
    }
    return .mac(choiceID: now)
  }
}
