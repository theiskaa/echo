import CoreGraphics
import EchoWire
import Testing

extension Focus {
  // A field whose caret stands at a place, `height` tall, all as shares of the display.
  static func field(at x: Double, _ y: Double, height: Double = 0.02, turn: UInt8 = 0) throws -> Focus {
    let caret = try #require(
      Region(x: Pointer.position(x), y: Pointer.position(y), width: 20, height: Pointer.position(height))
    )
    return Focus(window: nil, caret: caret, field: .text, turn: turn)
  }

  func caretBox() throws -> CGRect {
    let caret = try #require(self.caret)
    return CGRect(
      x: Pointer.share(caret.x),
      y: Pointer.share(caret.y),
      width: Pointer.share(caret.width),
      height: Pointer.share(caret.height)
    )
  }
}
