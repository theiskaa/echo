/// What the window shows of scanning a Mac's code: whether Echo may use the camera, whether the scan sheet is up, what
/// was wrong with the last read while the sheet says so, and how many codes were read and taken.
nonisolated struct ScanFacts: Equatable {
  /// Whether Echo may use the camera; nil where the device can't scan, which shows no Scan.
  var camera: CameraAccess?
  /// Whether the scan sheet is up, as ``ScanSheetRule`` says.
  var isUp = false
  /// The last read that wasn't a code to act on, while the sheet says so.
  var refused: ScanRead?
  /// How many codes were read and taken.
  var reads = 0
}
