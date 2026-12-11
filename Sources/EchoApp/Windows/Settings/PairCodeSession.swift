import EchoUI

/// What the sheet that pairs an iPhone or iPad keeps of its own while it is up.
struct PairCodeSession: Equatable {
  /// Why no code can show, though one was asked for.
  enum Trouble: Equatable {
    /// The sheet couldn't be left out of the picture this Mac shares, so nothing that must stay out of it is drawn.
    case inPicture
    /// This Mac has neither a local host name nor a route into the tailnet, so a code would say nowhere to dial.
    case nowhere
  }

  /// Whether the sheet is up; false as it goes away, still drawn.
  var isShown = true
  /// Whether the sheet's window is out of the picture this Mac shares, so a code may show.
  var leftOut = false
  /// Why no code can show, if one can't.
  var trouble: Trouble?
  /// The code on the sheet, if one shows.
  var code: QRModules?
  /// Whether the code carries this Mac's route into the tailnet.
  var hasRoute = true
  /// How many codes showed since the sheet opened, or since the person asked again.
  var shown = 0
  /// Whether the sheet stopped showing codes.
  var stopped = false
}
