import EchoWire

/// Which frame a decoded picture is, as it is drawn: its generation, its own number, so a picture drawn again is told
/// from a new one, and what it says of its detail: how finely it was encoded, and whether it is a key frame, one that
/// sharpens the picture before it, or a change of what shows.
public struct PictureTag: Sendable, Equatable {
  /// The generation it is of.
  public let generation: UInt32
  /// The frame's number, unique in its generation.
  public let frame: UInt32
  /// How finely it was encoded: lower is finer.
  public let qp: UInt8
  /// Whether it is a key frame.
  public let isKey: Bool
  /// Whether it only sharpens the picture before it, showing nothing new.
  public let isSharpening: Bool

  /// A tag.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - frame: The frame's number.
  ///   - qp: How finely it was encoded.
  ///   - isKey: Whether it is a key frame.
  ///   - isSharpening: Whether it only sharpens the picture before it.
  public init(generation: UInt32, frame: UInt32, qp: UInt8, isKey: Bool = false, isSharpening: Bool = false) {
    self.generation = generation
    self.frame = frame
    self.qp = qp
    self.isKey = isKey
    self.isSharpening = isSharpening
  }

  /// The tag of a frame as it came.
  ///
  /// - Parameter frame: The frame.
  public init(_ frame: Frame) {
    self.init(
      generation: frame.generation,
      frame: frame.id,
      qp: frame.qp,
      isKey: frame.flags.contains(.keyFrame),
      isSharpening: frame.flags.contains(.sharpening)
    )
  }

  /// Whether it shows a change of what is on the Mac's screen: neither a key frame nor one that only sharpens.
  public var isChange: Bool {
    !isKey && !isSharpening
  }
}
