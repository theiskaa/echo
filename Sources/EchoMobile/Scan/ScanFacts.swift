/// What the window shows of scanning a Mac's code: whether Echo may use the camera, whether the scan sheet is up, what
/// was wrong with the last read while the sheet says so, how many codes were read and taken, and the Mac just scanned
/// while the sheet waits on it.
nonisolated struct ScanFacts: Equatable {
  /// Whether Echo may use the camera; nil where the device can't scan, which shows no Scan.
  var camera: CameraAccess?
  /// Whether the sheet for adding a Mac is up, as ``ScanSheetRule`` says.
  var isUp = false
  /// Whether it shows the camera, as ``ScanSheetRule`` says.
  var showsCamera = false
  /// Whether it opened at its full height, the other ways in sight.
  var opensLarge = false
  /// The last read that wasn't a code to act on, while the sheet says so.
  var refused: ScanRead?
  /// How many codes were read and taken.
  var reads = 0
  /// What the Mac just scanned is called, while the sheet waits on it, as ``ScanSheetRule`` says.
  var waitsFor: String?
}
