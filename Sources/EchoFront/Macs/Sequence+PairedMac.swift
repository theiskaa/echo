import EchoLink

extension Sequence where Element == PairedMac {
  /// The paired Mac Settings on a Mac sent `id` for (``PairedMac/rowID``), if one is.
  ///
  /// - Parameter id: Its key alone.
  /// - Returns: The Mac.
  package func mac(row id: String) -> PairedMac? {
    first { $0.rowID == id }
  }

  /// The paired Mac kept by `id` (``PairedMac/choiceID``), if one is.
  ///
  /// - Parameter id: What it is kept by.
  /// - Returns: The Mac.
  package func mac(choiceID id: String) -> PairedMac? {
    first { $0.choiceID == id }
  }
}
