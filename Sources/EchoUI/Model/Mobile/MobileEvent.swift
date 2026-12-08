/// What the person does in the iPad's window.
public enum MobileEvent: Equatable, Sendable {
  /// What the views it shares with the Mac's window send: choosing a row, Open, Pair, Look Again.
  case main(MainEvent)
}
