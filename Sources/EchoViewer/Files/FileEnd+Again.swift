import EchoLink

extension FileEnd {
  /// Whether files dropped or picked that ended so may go again as they were: only when nothing of them landed, and
  /// what stopped them may pass, as the link did or as the other Mac is unlocked. Unanswered they may have landed, and
  /// a full disk or a file that can't be read would only stop them again.
  public var sendsAgain: Bool {
    switch self {
    case .cut, .dropped, .notOpened, .refused(.locked), .refused(.cantUseFolder):
      true
    case .landed, .unanswered, .refused, .failed, .displayChanged, .notKept, .notControlled:
      false
    }
  }
}
