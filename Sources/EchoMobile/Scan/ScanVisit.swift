/// A visit as the sheet for adding a Mac follows it while it waits on the Mac just scanned (``ScanSheetRule``).
nonisolated struct ScanVisit: Equatable {
  /// Whether it began with a scan.
  var scanned: Bool
  /// Whether its Mac let this device in.
  var letIn: Bool
  /// Whether it ended.
  var ended: Bool
}
