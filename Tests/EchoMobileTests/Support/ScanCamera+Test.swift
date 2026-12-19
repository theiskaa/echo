import Synchronization

@testable import EchoMobile

extension ScanCamera {
  /// A device that can't scan.
  static let none = ScanCamera(isSupported: { false }, isAvailable: { false }, access: { .restricted }, ask: {})

  /// A device that can scan, whose camera the person allows, or doesn't, as they are asked.
  ///
  /// - Parameters:
  ///   - access: Whether Echo may use the camera at first.
  ///   - answer: What the person says when asked.
  ///   - starts: Whether the scanner can start once the camera is allowed.
  /// - Returns: The camera.
  static func test(
    _ access: CameraAccess = .allowed,
    answer: CameraAccess = .allowed,
    starts: Bool = true
  ) -> ScanCamera {
    let now = Mutex(access)
    return ScanCamera(
      isSupported: { true },
      isAvailable: { starts && now.withLock { $0 } == .allowed },
      access: { now.withLock { $0 } },
      ask: { now.withLock { $0 = answer } }
    )
  }
}
