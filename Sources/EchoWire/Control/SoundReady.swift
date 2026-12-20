/// The viewer is ready for the sound a setup describes: its decoder and output are made. The shared Mac starts sound
/// only on this, for its newest ask and setup.
public struct SoundReady: WireMessage {
  static let kind: UInt8 = 34

  /// The ask, as the setup's answer named it.
  public let request: UInt32
  /// The setup's epoch.
  public let epoch: UInt32

  /// Ready; nil for a request or epoch of 0, which name none.
  ///
  /// - Parameters:
  ///   - request: The ask.
  ///   - epoch: The setup's epoch.
  public init?(request: UInt32, epoch: UInt32) {
    guard request != 0, epoch != 0 else {
      return nil
    }
    self.request = request
    self.epoch = epoch
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let request = try reader.u32()
    let epoch = try reader.u32()
    guard let ready = SoundReady(request: request, epoch: epoch) else {
      throw .unknownValue
    }
    self = ready
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(request)
    writer.u32(epoch)
  }
}
