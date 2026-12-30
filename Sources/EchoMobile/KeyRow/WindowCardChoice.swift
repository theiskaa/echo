import EchoUI

/// How the person has the card of the Mac's windows, as its menu says: the look, and whether the picture zooms to a
/// window as it is tapped.
nonisolated struct WindowCardChoice: Equatable, Sendable {
  /// How the windows show.
  var look = WindowCardLook.pictures
  /// Whether the picture zooms to a window as it is tapped.
  var zooms = true
}
