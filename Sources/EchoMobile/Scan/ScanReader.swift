#if os(iOS)
  import VisionKit

  /// Hears the system's scanner find codes, and hands over the text of each. A class because the scanner's delegate
  /// must be one.
  final class ScanReader: DataScannerViewControllerDelegate {
    /// Receives the text of each code read.
    var read: (String) -> Void

    /// Creates the reader.
    ///
    /// - Parameter read: Receives the text of each code read.
    init(read: @escaping (String) -> Void) {
      self.read = read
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
  }
#endif
