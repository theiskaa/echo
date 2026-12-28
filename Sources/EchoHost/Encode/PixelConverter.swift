import CoreVideo
import VideoToolbox

/// Converts captured BGRA to video-range YCbCr. Handing BGRA to the 4:4:4 encoder silently loses colour detail.
/// A class, as its session is VideoToolbox's and ends with it.
final class PixelConverter {
  private let session: VTPixelTransferSession
  private let pool: CVPixelBufferPool
  // Whether the last picture failed, so failures in a row, as a picture is tried again, are logged once.
  private var failed = false

  /// Creates a converter for pictures of one size.
  ///
  /// - Parameters:
  ///   - width: The width in pixels.
  ///   - height: The height in pixels.
  ///   - mode: The colour sampling the encoder takes.
  init?(width: Int, height: Int, mode: VideoMode = .current) {
    let format =
      switch mode {
      case .main444: kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange
      case .main420: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
      }
    var session: VTPixelTransferSession?
    var pool: CVPixelBufferPool?
    let attributes: [CFString: Any] = [
      kCVPixelBufferPixelFormatTypeKey: format,
      kCVPixelBufferWidthKey: width,
      kCVPixelBufferHeightKey: height,
      kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
    ]
    // Unsafe: both calls write the object they make through a pointer to a local that outlives the call.
    guard unsafe VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &session) == noErr,
      unsafe CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &pool) == kCVReturnSuccess,
      let session, let pool
    else {
      Log.picture.error("The picture converter couldn't start")
      return nil
    }
    // The viewer's shader decodes BT.709; any other matrix would shift every colour.
    let status = VTSessionSetProperty(
      session,
      key: kVTPixelTransferPropertyKey_DestinationYCbCrMatrix,
      value: kCVImageBufferYCbCrMatrix_ITU_R_709_2
    )
    guard status == noErr else {
      Log.picture.error("The converter refused the BT.709 matrix: \(status, privacy: .public)")
      VTPixelTransferSessionInvalidate(session)
      return nil
    }
    self.session = session
    self.pool = pool
  }

  /// Converts one picture.
  ///
  /// - Parameter source: A captured BGRA picture of this converter's size.
  /// - Returns: The converted picture, or nil when conversion failed.
  func convert(_ source: CVPixelBuffer) -> CVPixelBuffer? {
    var destination: CVPixelBuffer?
    // Unsafe: the pool writes the buffer it hands out through a pointer to a local that outlives the call.
    var status = unsafe CVPixelBufferPoolCreatePixelBuffer(nil, pool, &destination)
    if let destination {
      status = VTPixelTransferSessionTransferImage(session, from: source, to: destination)
    }
    let fails = status != noErr
    if fails, !failed {
      Log.picture.error("A picture couldn't be converted: \(status, privacy: .public); it is tried again")
    }
    failed = fails
    return fails ? nil : destination
  }

  deinit {
    VTPixelTransferSessionInvalidate(session)
  }
}
