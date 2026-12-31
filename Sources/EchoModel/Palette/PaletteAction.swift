/// What a row of the command palette does: one of Echo's own actions, or something on the Mac visited opened by name.
public enum PaletteAction: Hashable, Sendable {
  /// Sends files picked in the system's Files picker to where the Mac's pointer is.
  case sendFiles
  /// Sends photos picked in the system's Photos picker to where the Mac's pointer is.
  case sendPhotos
  /// Brings what was copied on the Mac.
  case bringCopied
  /// Takes control, or gives it back.
  case toggleControl
  /// Shows another of the Mac's displays, by its id, so a list that changed never takes it for another.
  case showDisplay(UInt32)
  /// Brings the Mac's window right behind the front one to the front.
  case lastWindow
  /// Fits the picture to the room.
  case fit
  /// Shows the picture one pixel per pixel.
  case actualSize
  /// Has the picture fill the screen of an iPad or an iPhone, or goes back to the page.
  case fullScreen
  /// Hears the Mac's sound, or mutes it.
  case toggleSound
  /// Shows the stats over the picture, or hides them.
  case toggleStats
  /// Shows the keys row, or hides it.
  case toggleKeys
  /// Brings Echo's keyboard up, or puts it away.
  case toggleKeyboard
  /// Hears the person talk, and types what they say.
  case talk
  /// Opens Customize Keys.
  case customizeKeys
  /// Switches how fingers point on the Mac: Trackpad or Touch.
  case switchPointing
  /// Opens Help › Gestures.
  case gestures
  /// Opens Settings.
  case settings
  /// Opens the page for adding a Mac, a sheet on iOS.
  case addMac
  /// Looks for the Macs again.
  case lookAgain
  /// Shows the list of Macs, to open another.
  case openAnotherMac
  /// Opens something on the Mac visited by name.
  case mac(MacThing)
  /// Leaves the visit.
  case disconnect
}
