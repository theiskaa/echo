/// What a tap on a Mac on the home on iOS does, the same at any width, which the row's end shows: the info button,
/// which shows the Mac's page, beside a tap that opens the Mac or shows that page, after "Switch" in blue where the tap
/// leaves the Mac open here for it; the word for pairing in blue beside
/// a tap that pairs; or a spinner.
public enum HomeRowAction: Hashable, Sendable {
  /// Opens the Mac watching, or tries it again where it didn't answer.
  case open
  /// Leaves the Mac open here and opens this one, under the word, "Switch".
  case switchTo(String)
  /// Shows the Mac's page, which says what to do.
  case page
  /// Pairs with a Mac found nearby, under the word, "Pair"; where `opens` is false, it shows the Mac's page instead,
  /// where this device is named before its first pairing.
  case pair(String, opens: Bool)
  /// Shows the visit being opened, where it stands.
  case busy

  /// Whether the row's end is the info button's room: on a paired Mac's row, and on the row of a Mac being opened,
  /// whose spinner stands where the info button does, so the one gives way to the other in place.
  public var endsInSlot: Bool {
    switch self {
    case .open, .switchTo, .page, .busy: true
    case .pair: false
    }
  }

  /// Whether the row's end is the info button, which shows the Mac's page: on a paired Mac's row.
  public var hasInfo: Bool {
    switch self {
    case .open, .switchTo, .page: true
    case .pair, .busy: false
    }
  }
}
