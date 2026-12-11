/// What the window on iOS shows beside its Macs.
public enum MobileStageState: Equatable, Sendable {
  /// The page of the Mac chosen, with the field for this device's name above Open until it first pairs, and under
  /// Open, for one out of reach that can't be reached away, how to reach it there, in place of the page's own note.
  case mac(MacPageState, naming: NameFieldState?, away: AwayNoteState?)
  /// The page for adding a Mac, also shown while no Mac is known.
  case add(AddMacPageState)
  /// Connecting to the Mac chosen, with its words. Its Cancel is the bar's.
  case connecting(ViewerMessage)
  /// A message: a visit's code to check, a wait or how it ended, or, with no Mac to show, why Echo can't start.
  case message(ViewerMessage)
  /// The Mac's picture.
  case picture
  /// Nothing on the page's ground, while the Macs this device knows are read as the window opens, so no page shows
  /// before the one chosen.
  case ground
}
