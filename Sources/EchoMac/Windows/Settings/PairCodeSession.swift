import EchoUI

/// What the sheet that pairs an iPhone or iPad keeps of its own, from when it is asked for until it has gone from the
/// screen.
struct PairCodeSession: Equatable {
  /// Why no code can show, though one was asked for.
  enum Trouble: Equatable {
    /// The sheet couldn't be left out of the picture this Mac shares, so nothing that must stay out of it is drawn.
    case inPicture
    /// This Mac has neither a local host name nor a route into the tailnet, so a code would say nowhere to dial.
    case nowhere
    /// This Mac keeps too much of what connections left to let a device in until Echo opens again.
    case full
  }

  /// Whether the sheet is up; false as it goes away, still drawn.
  var isShown = true
  /// The sheet's own window while the picture this Mac shares is asked to leave it out, until the sheet has gone.
  var window: Int?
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
  /// The device that scanned a code and waits for Allow, as the sheet last heard.
  var asking: String?
  /// Whether the sheet was asked for while it went away: it comes up again once it has gone.
  var wanted = false

  /// The person asked again, on a sheet that stopped or couldn't show a code: it starts over.
  mutating func startOver() {
    stopped = false
    trouble = nil
    shown = 0
  }

  /// The sheet closes: its code goes at once, and whoever waited for Allow is its concern no more. Its window stays
  /// asked out of the picture until the sheet has gone from the screen.
  mutating func close() {
    isShown = false
    code = nil
    asking = nil
  }

  /// A code can't show: the one up goes, and the sheet says why. Nothing changes on a sheet that closed.
  ///
  /// - Parameter trouble: Why.
  /// - Returns: Whether the sheet now says so.
  mutating func fail(_ trouble: Trouble) -> Bool {
    guard isShown else {
      return false
    }
    self.trouble = trouble
    code = nil
    return true
  }

  /// A new code takes the place of the one showing.
  ///
  /// - Parameters:
  ///   - code: The code.
  ///   - hasRoute: Whether it carries this Mac's route into the tailnet.
  mutating func show(_ code: QRModules, hasRoute: Bool) {
    self.code = code
    self.hasRoute = hasRoute
    shown += 1
  }

  /// The code showing goes, and none takes its place.
  ///
  /// - Parameter stopping: Whether the sheet stops until the person asks for a code again.
  mutating func hide(stopping: Bool) {
    code = nil
    stopped = stopping
  }
}
