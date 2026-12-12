#if os(iOS)
  import VisionKit

  /// Hears the system's scanner find codes, and hands over the text of each; hears it stop by itself too, and says
  /// so. A class because the scanner's delegate must be one.
  final class ScanReader: DataScannerViewControllerDelegate {
    /// Receives the text of each code read.
    var read: (String) -> Void
    /// Called when the scanner couldn't start, or stopped by itself.
    var failed: () -> Void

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
      for case .barcode(let code) in addedItems {
        if let text = code.payloadStringValue {
          read(text)
        }
      }
    }

    func dataScanner(
      _ dataScanner: DataScannerViewController,
      becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
    ) {
      Log.scan.error("The scanner stopped: \(String(describing: error), privacy: .public)")
      failed()
    }
  }
#endif
