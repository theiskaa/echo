import EchoModel

/// The open visit as the command palette lists its rows: the Mac's name, where the visit stands, what the View menu
/// says of the picture, the Mac's displays and the way out.
package struct PaletteVisit: Equatable {
  /// The Mac's name.
  package var name: String
  /// Where the visit stands.
  package var standing: PaletteStanding
  /// What the View menu shows of the visit: Take Control or Give Back Control, the stats, the zoom and the sound.
  package var viewer: ViewerMenuState
  /// Whether the zoom is neither Fit nor 100%.
  package var between = false
  /// The Mac's displays by name, in order; empty while it has one.
  package var displays: [String] = []
  /// The id of each of `displays`, in the same order, which a Show row names.
  package var displayIDs: [UInt32] = []
  /// The display shown, by its place.
  package var shownDisplay = 0
  /// "Disconnect", or "Cancel" before the Mac let this device in.
  package var leave: String

  /// Creates the visit's facts.
  package init(
    name: String,
    standing: PaletteStanding,
    viewer: ViewerMenuState,
    between: Bool = false,
    displays: [String] = [],
    displayIDs: [UInt32] = [],
    shownDisplay: Int = 0,
    leave: String
  ) {
    self.name = name
    self.standing = standing
    self.viewer = viewer
    self.between = between
    self.displays = displays
    self.displayIDs = displayIDs
    self.shownDisplay = shownDisplay
    self.leave = leave
  }
}
