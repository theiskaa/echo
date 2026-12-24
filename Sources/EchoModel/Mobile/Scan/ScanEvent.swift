/// What the person does to add a Mac on iOS, in its sheet, and what the camera reads.
public enum ScanEvent: Equatable, Sendable {
  /// Adds a Mac: asks for the camera the first time, then opens the sheet for adding a Mac, scanning where the camera
  /// can.
  case open
  /// The camera read a code.
  case read(CodeText)
  /// The sheet's ✕, Cancel after a read, or the sheet put away.
  case cancel
  /// Other ways to add a Mac, on the home with no Mac and in the introduction: opens the sheet at its full height, the
  /// other ways in sight, and never asks for the camera.
  case otherWays
  /// Type Its Name Instead, under the camera: the sheet stands at its full height with the field for a Mac's name ready
  /// to type in.
  case typeName
  /// The camera couldn't start, or stopped by itself.
  case failed
}
