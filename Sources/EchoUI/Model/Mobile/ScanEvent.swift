/// What the person does to scan a Mac's code on iOS, and what the camera reads.
public enum ScanEvent: Equatable, Sendable {
  /// Scan, on the page for adding a Mac: asks for the camera the first time, then opens the scan sheet.
  case open
  /// The camera read a code.
  case read(CodeText)
  /// Cancel, or the sheet put away.
  case cancel
  /// Other ways to add a Mac, under the camera: puts the sheet away and opens the page for adding a Mac.
  case otherWays
  /// The camera couldn't start, or stopped by itself.
  case failed
}
