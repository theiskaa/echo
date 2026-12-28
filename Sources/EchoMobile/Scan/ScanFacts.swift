/// What the window shows of scanning a Mac's code: whether Echo may use the camera, whether the scan sheet is up, what
/// was wrong with the last read while the sheet says so, whether the system took the camera away, and the Mac just
/// scanned while the sheet waits on it.
nonisolated struct ScanFacts: Equatable {
  /// Whether Echo may use the camera; nil where the device can't scan, which shows no Scan.
  var camera: CameraAccess?
  /// Whether the sheet for adding a Mac is up, as ``ScanSheetRule`` says.
  var isUp = false
  /// Whether it shows the camera, as ``ScanSheetRule`` says.
  var showsCamera = false
  /// Whether the system took that camera away, as another app shares the screen with Echo.
  var interrupted = false
  /// How many times the person chose to type a Mac's name in it, rather than scan.
  var nameAsks = 0
  /// The last read that wasn't a code to act on, while the sheet says so.
  var refused: ScanRead?
  /// What the Mac just scanned is called, while the sheet waits on it, as ``ScanSheetRule`` says.
  var waitsFor: String?

  /// Whether the sheet keeps the camera's room: while it shows the camera, and through the wait its read began, so
  /// the sheet stands as tall after a read as before it.
  var keepsCamera: Bool {
    showsCamera || waitsFor != nil
  }

  /// Whether scanning is all the sheet is for: the camera, with no other way to add a Mac in sight, also while it
  /// waits on the Mac the camera read.
  var scansAlone: Bool {
    keepsCamera && nameAsks == 0
  }
}
