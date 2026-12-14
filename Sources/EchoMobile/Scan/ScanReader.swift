#if os(iOS)
  import VisionKit

  /// Hears the system's scanner find codes, and hands over the text of each, once for each text a code in view reads
  /// as: a code first found with no text it can read is handed over once the scanner reads one. Hears it stop by
  /// itself too, and says so. A class because the scanner's delegate must be one.
  final class ScanReader: DataScannerViewControllerDelegate {
    /// Receives the text of each code read.
    var read: (String) -> Void
    /// Called when the scanner couldn't start, or stopped by itself.
    var failed: () -> Void
    // The text each code in view was last handed over as.
    private var handed: [RecognizedItem.ID: String] = [:]

    /// Creates the reader.
    ///
    /// - Parameters:
    ///   - read: Receives the text of each code read.
    ///   - failed: Called when the scanner couldn't start, or stopped by itself.
    init(read: @escaping (String) -> Void, failed: @escaping () -> Void) {
      self.read = read
      self.failed = failed
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController,
      didAdd addedItems: [RecognizedItem],
      allItems: [RecognizedItem]
    ) {
      hand(addedItems)
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController,
      didUpdate updatedItems: [RecognizedItem],
      allItems: [RecognizedItem]
    ) {
      hand(updatedItems)
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController,
      didRemove removedItems: [RecognizedItem],
      allItems: [RecognizedItem]
    ) {
      for item in removedItems {
        handed[item.id] = nil
      }
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController,
      becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
    ) {
      Log.scan.error("The scanner stopped: \(String(describing: error), privacy: .public)")
      failed()
    }

    // Hands over the text of each code among `items` that reads as one it wasn't handed over as.
    private func hand(_ items: [RecognizedItem]) {
      for item in items {
        guard case .barcode(let code) = item, let text = code.payloadStringValue, handed[item.id] != text else {
          continue
        }
        handed[item.id] = text
        read(text)
      }
    }
  }
#endif
