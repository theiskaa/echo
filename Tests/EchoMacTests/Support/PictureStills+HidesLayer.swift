@testable import EchoMac

extension PictureStills {
  /// Whether the layer waits behind the stills for a first picture.
  var hidesLayer: Bool {
    cover.live != .shown
  }
}
