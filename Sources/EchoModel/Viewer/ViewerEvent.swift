/// What the person does in a visit: its header's controls, its messages, and on the picture.
public enum ViewerEvent: Equatable, Sendable {
  /// Only watch: nothing typed or clicked is sent.
  case watch
  /// Control the other Mac.
  case control
  /// Takes control, or gives it back.
  case toggleControl
  /// Shows or hides the stats.
  case toggleStats
  /// Fit or 100%.
  case scale(ViewerScale)
  /// Shows the display with this id, as the list it was chosen from names it.
  case showDisplay(UInt32)
  /// Always Open on This Display: from now on the Mac opens on the display with this id, or on its main one with nil.
  case alwaysOpen(on: UInt32?)
  /// Disconnect, Cancel or Close.
  case leave
  /// Opens the same Mac again after the visit ended: Open Again, Try Again, Ask Again.
  case again
  /// Closes the window once the visit has ended.
  case close
  /// Forgets the Mac this one pairs with at that address and pairs again, comparing a code.
  case pairAgain
  /// Gets the newer Echo the other Mac asked for.
  case download
  /// Scans the Mac's code again after the visit a scan began ended: Scan Again.
  case scanAgain
  /// Opens Echo's page in the system's Settings, where Local Network is turned on: Open Settings.
  case openSystemSettings
  /// The code here isn't the one the other Mac shows.
  case codesDiffer
  /// The code here matches the one the other Mac shows.
  case codesMatch
  /// Asks the other Mac for the picture again after it stopped.
  case retryPicture
  /// Cancels the files going to the other Mac or coming from it, or puts away files waiting to be asked for
  /// or to be sent again.
  case cancelTransfer
  /// Sends the files that failed again, from the card that says so.
  case sendAgain
  /// Asks for the files waiting, copied on the other Mac.
  case bringFiles
  /// Opens the system's share sheet with the files brought here and saved, from the card that says where they are.
  case shareFiles
  /// Plays the other Mac's sound here (true), or mutes it (false), as the speaker pressed offered.
  case wantSound(Bool)
  /// Types this password at the other Mac's lock screen and presses Return, once; it is never kept.
  case unlock(HiddenText)
}
