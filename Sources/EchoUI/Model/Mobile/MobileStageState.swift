/// What the iPad's window shows beside its Macs.
public enum MobileStageState: Equatable, Sendable {
  /// The page of the Mac chosen.
  case mac(MacPageState)
  /// The page for adding a Mac, also shown while no Mac is known.
  case add(AddMacPageState)
  /// A message with no Mac to show, as when this iPad's key can't be read.
  case message(ViewerMessage)
}
