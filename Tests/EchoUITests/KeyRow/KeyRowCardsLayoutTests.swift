import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct KeyRowCardsLayoutTests {
  @Test("stacked, the middle has the first line to itself and the side cards the two ends of the next")
  func stacked() throws {
    let image = try drawn(stacked: true, left: true)
    #expect(image.height == 2 * 10 + Int(KeyRowLayout.cardGap))
    #expect(try colour(image, 50, 5) == .green)
    #expect(try colour(image, 2, 5) == .green)
    #expect(try colour(image, 5, 20) == .red)
    #expect(try colour(image, 50, 20) == .none)
    #expect(try colour(image, 95, 20) == .blue)
  }

  @Test("stacked with no left card, the middle keeps the first line")
  func stackedWithoutLeft() throws {
    let image = try drawn(stacked: true, left: false)
    #expect(try colour(image, 50, 5) == .green)
    #expect(try colour(image, 5, 20) == .none)
  }

  @Test("on one line the middle takes what the side cards and the gaps leave")
  func oneLine() throws {
    let image = try drawn(stacked: false, left: true)
    #expect(image.height == 10)
    #expect(try colour(image, 5, 5) == .red)
    #expect(try colour(image, 12, 5) == .none)
    #expect(try colour(image, 18, 5) == .green)
    #expect(try colour(image, 82, 5) == .green)
    #expect(try colour(image, 95, 5) == .blue)
  }

  // The colour a point of the cards shows.
  private enum Shown {
    case none, red, green, blue
  }

  // Three cards 100 pt across: the side ones 10 pt wide, the middle as wide as it may stand, each a colour.
  private func drawn(stacked: Bool, left: Bool) throws -> CGImage {
    let cards = KeyRowCardsLayout(stacked: stacked) {
      if left {
        Color(red: 1, green: 0, blue: 0)
          .frame(width: 10, height: 10)
          .keyRowCard(.left)
      }
      Color(red: 0, green: 1, blue: 0)
        .frame(height: 10)
      Color(red: 0, green: 0, blue: 1)
        .frame(width: 10, height: 10)
        .keyRowCard(.right)
    }
    let renderer = ImageRenderer(content: cards)
    renderer.proposedSize = ProposedViewSize(width: 100, height: nil)
    return try #require(renderer.cgImage)
  }

  private func colour(_ image: CGImage, _ x: Int, _ y: Int) throws -> Shown {
    var pixel = [UInt8](repeating: 0, count: 4)
    let context = try #require(
      CGContext(
        data: &pixel,
        width: 1,
        height: 1,
        bitsPerComponent: 8,
        bytesPerRow: 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    context.draw(image, in: CGRect(x: -x, y: y + 1 - image.height, width: image.width, height: image.height))
    guard pixel[3] > 128 else {
      return .none
    }
    return pixel[0] > 128 ? .red : pixel[1] > 128 ? .green : .blue
  }
}
