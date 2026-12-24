extension MobileStageState {
  /// What a visit says on the page while it has no picture: connecting, or a message, as a code to check, a wait or how
  /// it ended. The two are one note in one place (``VisitNotePage``), so one giving way to the other, as connecting
  /// fails or Try Again connects again, changes what the note says and never where it stands. Nil for every other
  /// page.
  public var note: ViewerMessage? {
    switch self {
    case .connecting(let message), .message(let message): message
    case .welcome, .mac, .add, .picture, .ground: nil
    }
  }
}
