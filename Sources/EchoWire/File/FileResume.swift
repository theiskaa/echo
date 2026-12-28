/// The viewer's first message of a stream that takes up a transfer the link cut, in place of an offer or a fetch: the
/// offer the transfer began with, which must be exactly the one the other Mac holds. It names no file. Its purpose
/// says which way the transfer goes: a drop, or files sent to be kept, from the viewer, or copied files or a picture
/// from the shared Mac; never a drag out of the picture, which neither Mac holds, so none is made or read for one.
public struct FileResume: WireMessage {
  static let kind: UInt8 = 13

  /// The offer the transfer began with.
  public let offer: FileOffer

  /// Creates a resume; nil for a drag's offer, which is never taken up.
  ///
  /// - Parameter offer: The offer the transfer began with.
  public init?(offer: FileOffer) {
    guard offer.purpose != .dragged else {
      return nil
    }
    self.offer = offer
  }

  init(from reader: inout ByteReader) throws(WireError) {
    guard let resume = FileResume(offer: try FileOffer(from: &reader)) else {
      throw .unknownValue
    }
    self = resume
  }

  func write(to writer: inout ByteWriter) {
    offer.write(to: &writer)
  }

  /// Whether the shared Mac may refuse it so: a drop, or files sent to be kept, it takes up only as it would take the
  /// offer, room among it; a copy it sends only while the viewer may control it, and while it holds it.
  ///
  /// - Returns: Whether it may answer this resume.
  public func allows(_ refusal: FileRefusal) -> Bool {
    switch refusal {
    case .notAllowed, .locked, .gone: true
    case .noRoom: sharedMacReceives
    case .cantUseFolder, .tooManyItems: false
    }
  }

  /// Whether the shared Mac is the receiver, taking up a drop or files sent to be kept, and so answers it, with where
  /// it stands, a refusal, or the last word of one that had ended there; else the viewer is, and the shared Mac answers
  /// its `held`.
  public var sharedMacReceives: Bool {
    offer.purpose == .dropped || offer.purpose == .kept
  }
}
