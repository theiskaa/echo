/// What the window on iOS shows beside its Macs.
public enum MobileStageState: Equatable, Sendable {
  /// With no Mac known yet, what to do to add the first one, in the home's words (``HomeState/empty``).
  case welcome
  /// The page of the Mac chosen, with what iOS adds to it.
  case mac(MobileMacPageState)
  /// The page for adding a Mac.
  case add(AddMacPageState)
  /// Connecting to the Mac chosen, with its words. Its Cancel is the bar's.
  case connecting(ViewerMessage)
  /// A message: a visit's code to check, a wait or how it ended, or, with no Mac to show, why Echo can't start.
  case message(ViewerMessage)
  /// The Mac's picture.
  case picture
  /// Nothing on the page's ground, while the Macs this device knows are read as the window opens, so no page shows
  /// before the one chosen, and under the introduction.
  case ground
}
