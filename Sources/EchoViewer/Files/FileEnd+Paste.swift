import EchoLink

extension FileEnd {
  /// Whether what was copied for a paste that ended so goes again with the next ⌘V: only when sending it again may
  /// paste it on the other Mac. Pasted, it went, and unanswered it may have, so sending it again could paste it twice;
  /// too big, too many items, no room, no folder to take it or unreadable, it would only fail again, and hold back
  /// every ⌘V while it stays copied, so the next ⌘V pastes what the other Mac holds instead.
  public var pastesAgain: Bool {
    switch self {
    case .landed, .unanswered, .refused(.noRoom), .refused(.tooManyItems), .refused(.cantUseFolder),
      .failed(.couldntRead), .failed(.noRoom), .failed(.badEntry), .displayChanged, .notKept, .notControlled:
      false
    case .refused, .failed, .cut, .dropped, .notOpened:
      true
    }
  }
}
