#if os(iOS)
  import SwiftUI
  import VisionKit

  /// The camera in the scan sheet: the system's own scanner, reading QR codes one at a time, with its guidance, its
  /// highlight and pinch to zoom. It hands over the text of each code it reads and decides nothing: what a read means
  /// is ``ScanRule``'s, and whether it runs is ``ScanSheetRule``'s, so it stops as that says and as its sheet goes.
  struct ScanCameraView: UIViewControllerRepresentable {
    /// Whether it scans now.
    let runs: Bool
    /// Receives the text of each code read.
    let read: (String) -> Void

    func makeCoordinator() -> ScanReader {
      ScanReader(read: read)
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
      let scanner = DataScannerViewController(
        recognizedDataTypes: [.barcode(symbologies: [.qr])],
        recognizesMultipleItems: false,
        isPinchToZoomEnabled: true,
        isGuidanceEnabled: true,
        isHighlightingEnabled: true
      )
      scanner.delegate = context.coordinator
      return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
      context.coordinator.read = read
      guard runs else {
        scanner.stopScanning()
        return
      }
      guard !scanner.isScanning else {
        return
      }
      do {
        try scanner.startScanning()
      } catch {
        Log.scan.error("The scanner didn't start: \(String(describing: error), privacy: .public)")
      }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: ScanReader) {
      scanner.stopScanning()
    }
  }
#endif
