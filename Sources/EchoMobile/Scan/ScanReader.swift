#if os(iOS)
  import AVFoundation
  import VisionKit

  /// Hears the system's scanner find codes, and hands over the text of each, once for each text a code in view reads
  /// as: a code first found with no text it can read is handed over once the scanner reads one. Hears it stop by
  /// itself too, and the system take the camera away while another app shares the screen, and says so. A class because
  /// the scanner's delegate must be one.
  final class ScanReader: DataScannerViewControllerDelegate {
    /// Receives the text of each code read.
    var read: (String) -> Void
    /// Called when the scanner couldn't start, or stopped by itself.
    var failed: () -> Void
    /// Called as the system takes the camera away for another app beside Echo, and as it gives it back.
    var interrupted: (Bool) -> Void
    // What hears the camera taken away and given back.
    private var watches: [any NSObjectProtocol] = []
    // The text each code in view was last handed over as.
    private var handed: [RecognizedItem.ID: String] = [:]

    /// Creates the reader.
    ///
    /// - Parameters:
    ///   - read: Receives the text of each code read.
    ///   - failed: Called when the scanner couldn't start, or stopped by itself.
    ///   - interrupted: Called as the system takes the camera away for another app beside Echo, and as it gives it
    ///     back.
    init(
      read: @escaping (String) -> Void,
      failed: @escaping () -> Void,
      interrupted: @escaping (Bool) -> Void
    ) {
      self.read = read
      self.failed = failed
      self.interrupted = interrupted
      // From any session, as the scanner doesn't hand out its own, and Echo has no other.
      let center = NotificationCenter.default
      watches = [
        center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: nil, queue: .main) {
          [weak self] note in
          let shared = AVCaptureSession.InterruptionReason.videoDeviceNotAvailableWithMultipleForegroundApps
          if note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int == shared.rawValue {
            MainActor.assumeIsolated { self?.interrupted(true) }
          }
        },
        center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: nil, queue: .main) {
          [weak self] _ in
          MainActor.assumeIsolated { self?.interrupted(false) }
        },
      ]
    }

    isolated deinit {
      watches.forEach(NotificationCenter.default.removeObserver)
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
