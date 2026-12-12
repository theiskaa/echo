/// What stands under the camera in the scan sheet.
public enum ScanUnder: Equatable, Sendable {
  /// How to scan: where the Mac shows its code, and to point the device at it.
  case aim(String)
  /// What was wrong with the last read, such as that it isn't an Echo code, in the place of how to scan.
  case note(String)
}
