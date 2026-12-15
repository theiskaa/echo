/// The shared Mac's answer to the viewer's newest ask to hear it, and later, the news that it stopped on its own. Sent
/// only to a viewer that asked.
public struct SoundState: WireMessage {
  static let kind: UInt8 = 33

  /// The ask it answers.
  public let request: UInt32
  /// The answer.
  public let answer: SoundAnswer

  /// An answer; nil for request 0, which names none.
  ///
  /// - Parameters:
  ///   - request: The ask it answers.
  ///   - answer: The answer.
  public init?(request: UInt32, answer: SoundAnswer) {
    guard request != 0 else {
      return nil
    }
    self.request = request
    self.answer = answer
  }

  // The request, the answer's kind, and a setup's epoch, profile and cookie length, before the cookie.
  private static let fixedBytes = 4 + 1 + 4 + 1 + 2

  var capacity: Int {
    Self.fixedBytes + SoundSetup.longestCookie
  }

  init(from reader: inout ByteReader) throws(WireError) {
    request = try reader.u32()
    guard request != 0 else {
      throw .unknownValue
    }
    switch try reader.u8() {
    case 0: answer = .off
    case 1: answer = .denied
    case 2: answer = .unavailable
    case 3: answer = .configured(try SoundSetup(from: &reader))
    case 4: answer = .listening
    case 5: answer = .stopped
    case 6: answer = .asking
    default: throw .unknownValue
    }
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(request)
    switch answer {
    case .off: writer.u8(0)
    case .denied: writer.u8(1)
    case .unavailable: writer.u8(2)
    case .configured(let setup):
      writer.u8(3)
      setup.write(to: &writer)
    case .listening: writer.u8(4)
    case .stopped: writer.u8(5)
    case .asking: writer.u8(6)
    }
  }
}
