import EchoWire
import Foundation
import VideoToolbox

extension Frame {
  /// Whether this Mac decodes the sample picture, which takes the hardware decoder a viewer draws with: a test whose
  /// visit needs its picture drawn runs only where it does.
  public static var pictureDecodes: Bool {
    VTIsHardwareDecodeSupported(kCMVideoCodecType_HEVC)
  }

  /// A key frame the shared Mac's encoder made of a grey picture 64 pixels square: sent by a test's shared Mac, it
  /// draws in its viewer as a real picture does.
  ///
  /// - Parameters:
  ///   - id: The frame's ID.
  ///   - generation: The run of frames it is of, which the Mac's start of its picture names.
  /// - Returns: The frame.
  public static func picture(id: UInt32 = 1, generation: UInt32 = 1) -> Frame {
    let parameterSets = [
      "QAEMA///BAgAAAMAvggAAAMAAB4AAAzAkA==",
      "QgEDBAgAAAMAvggAAAMAAB4AAJAChAg4GHxAZ3IpDFz8J6F9Q3qh/VQR6qgn1VQV6qqC/VVUGeqqqU3AgICA/hAIIA==",
      "RAHAcvBbJA==",
    ]
    .compactMap { Data(base64Encoded: $0) }
    guard let units = Data(base64Encoded: "AAAAEygBrw5aevaU7oBQWryud/CkKWw="),
      let frame = Frame(
        id: id,
        generation: generation,
        flags: .keyFrame,
        qp: 40,
        capturedAt: 1,
        encodedAt: 2,
        parameterSets: parameterSets,
        units: units
      )
    else {
      fatalError("the sample picture's bytes are not a frame")
    }
    return frame
  }
}
