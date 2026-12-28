import CoreVideo

extension CVPixelBuffer {
  /// A 4:4:4 picture of 64 by 40 pixels, as the decoder hands them over.
  ///
  /// - Returns: The picture, or nil when none could be made.
  package static func small() -> CVPixelBuffer? {
    let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
    var buffer: CVPixelBuffer?
    let status = CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, attributes, &buffer)
    return status == kCVReturnSuccess ? buffer : nil
  }
}
