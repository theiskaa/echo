import CoreGraphics
import Foundation
import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct ActionRowTests {
  @Test("a row that does what can't be undone is in red, and any other in the label's colour")
  func red() throws {
    #expect(try hasRed(ActionRow(title: "Forget", isDestructive: true) {}))
    #expect(try !hasRed(ActionRow(title: "Rename") {}))
  }

  // Whether any of what the row draws is far redder than it is green.
  private func hasRed(_ row: ActionRow) throws -> Bool {
    let image = try #require(ImageRenderer(content: row.frame(width: 200)).cgImage)
    let side = (width: image.width, height: image.height)
    var bytes = [UInt8](repeating: 0, count: side.width * side.height * 4)
    let context = try #require(
      CGContext(
        data: &bytes,
        width: side.width,
        height: side.height,
        bitsPerComponent: 8,
        bytesPerRow: side.width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    context.draw(image, in: CGRect(x: 0, y: 0, width: side.width, height: side.height))
    return stride(from: 0, to: bytes.count, by: 4)
      .contains { Int(bytes[$0]) - Int(bytes[$0 + 1]) > 80 }
  }
}
