/// What the person does to add a Mac on iOS, in its sheet, and what the camera reads.
public enum ScanEvent: Equatable, Sendable {
  /// Adds a Mac: asks for the camera the first time, then opens the sheet for adding a Mac, or turns the one that shows
  /// the other ways, scanning where the camera can.
  case open
  /// The camera read a code.
  case read(HiddenText)
  /// The sheet's ✕, Cancel after a read, or the sheet put away.
  case cancel
  /// Other ways to add a Mac, on the home with no Mac or in the introduction: opens the sheet with them and no camera,
  /// which isn't asked for until the person scans.
  case otherWays
  /// Type Its Name Instead, under the camera, or Add by Name on the page of a Mac out of reach: the sheet stands with
  /// the field for a Mac's name alone, ready to type in, and goes up so where it is down, with no camera asked for.
  case typeName
  /// The camera couldn't start, or stopped by itself.
  case failed
  /// The system took the camera away, as another app shares the screen with Echo, or gave it back.
  case interrupted(Bool)
}
