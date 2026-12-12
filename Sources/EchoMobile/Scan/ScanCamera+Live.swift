#if os(iOS)
  import AVFoundation
  import VisionKit

  extension ScanCamera {
    /// The device's own: the system's scanner says whether it runs here and can start now, and the system's capture
    /// says whether Echo may use the camera, and asks.
    static let live = ScanCamera(
      isSupported: { DataScannerViewController.isSupported },
      isAvailable: { DataScannerViewController.isAvailable },
      access: {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined: .notAsked
        case .authorized: .allowed
        case .restricted: .restricted
        case .denied: .denied
        @unknown default: .denied
        }
      },
      ask: { _ = await AVCaptureDevice.requestAccess(for: .video) }
    )
  }
#endif
