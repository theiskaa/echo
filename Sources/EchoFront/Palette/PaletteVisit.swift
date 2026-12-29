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
  /// The Mac's displays, in order; empty while it has one.
  package var displays: [DisplayChoice] = []
  /// The id of the display shown; nil while the Mac has one.
  package var shownDisplay: UInt32?
  /// "Disconnect", or "Cancel" before the Mac let this device in.
  package var leave: String
  /// What the Mac can open by name, listed while it is controlled; nothing on a Mac, whose palette never asks.
  package var named: NamedThings

  /// Creates the visit's facts.
  package init(
    name: String,
    standing: PaletteStanding,
    viewer: ViewerMenuState,
    displays: [DisplayChoice] = [],
    shownDisplay: UInt32? = nil,
    leave: String,
    named: NamedThings = NamedThings()
  ) {
    self.name = name
    self.standing = standing
    self.viewer = viewer
    self.displays = displays
    self.shownDisplay = shownDisplay
    self.leave = leave
    self.named = named
  }
}
