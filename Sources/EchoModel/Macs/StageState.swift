/// What the card's stage shows under its header.
public enum StageState: Equatable, Sendable {
  /// Nothing yet, for the moment Echo reads which Macs are paired as it opens.
  case reading
  /// The page of the Mac chosen in the sidebar.
  case mac(MacPageState)
  /// The pair page, for the plus beside the list of Macs, or for no Macs yet.
  case pair(PairPageState)
  /// Connecting, with its words and Cancel.
  case connecting(ViewerMessage)
  /// A visit without a picture: a code to check, a wait, or how it ended.
  case message(ViewerMessage)
  /// The other Mac's picture.
  case picture
}
