#if os(iOS)
  import SwiftUI
  import VisionKit

  /// The camera in the scan sheet: the system's own scanner, reading QR codes one at a time, with its guidance, its
  /// highlight and pinch to zoom. It hands over the text of each code it reads and decides nothing: what a read means
  /// is ``ScanRule``'s, and whether it runs is ``ScanSheetRule``'s, so it stops as that says and as its sheet goes. A
  /// scanner that can't start, or stops by itself, says so, so the person is never left at a dead camera.
  struct ScanCameraView: UIViewControllerRepresentable {
    /// Whether it scans now.
    let runs: Bool
    /// Receives the text of each code read.
    let read: (String) -> Void
    /// Called when the scanner couldn't start, or stopped by itself.
    let failed: () -> Void
    /// Called as the system takes the camera away for another app beside Echo, and as it gives it back.
    let interrupted: (Bool) -> Void

    func makeCoordinator() -> ScanReader {
      ScanReader(read: read, failed: failed, interrupted: interrupted)
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
      let scanner = DataScannerViewController(
        recognizedDataTypes: [.barcode(symbologies: [.qr])],
        recognizesMultipleItems: false,
        // On unless said otherwise: the scanner then also follows what it found from frame to frame, for as long as the
        // camera runs. A code is read once, so nothing needs following.
        isHighFrameRateTrackingEnabled: false,
        isPinchToZoomEnabled: true,
        isGuidanceEnabled: true,
        isHighlightingEnabled: true
      )
      scanner.delegate = context.coordinator
      return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
      context.coordinator.read = read
      context.coordinator.failed = failed
      context.coordinator.interrupted = interrupted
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
        // Unstructured: says so once this update is over, as nothing a view draws from may change during one.
        Task { [reader = context.coordinator] in
          reader.failed()
        }
      }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: ScanReader) {
      scanner.stopScanning()
    }
  }
#endif
