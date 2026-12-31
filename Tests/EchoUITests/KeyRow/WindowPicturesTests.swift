import CoreGraphics
import Foundation
import Testing

@testable import EchoUI

@MainActor
struct WindowPicturesTests {
  @Test("a picture that comes while the windows fly shows once they stand, but not of a window gone meanwhile")
  func holds() throws {
    let context = CGContext(
      data: nil,
      width: 1,
      height: 1,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    let picture = try #require(context?.makeImage())
    let pictures = WindowPictures()
    let card = UUID()
    pictures.show(picture, of: 1)
    pictures.hold(for: card, opens: true)
    pictures.show(picture, of: 2)
    pictures.show(picture, of: 3)
    #expect(Set(pictures.images.keys) == [1])
    pictures.keep([1, 2])
    pictures.release(for: card, standing: true)
    #expect(Set(pictures.images.keys) == [1, 2])
    pictures.show(picture, of: 4)
    #expect(pictures.images[4] != nil)
  }

  @Test("the windows are told to have landed as they stand on the card, and not as they went back to the picture")
  func lands() {
    let pictures = WindowPictures()
    let card = UUID()
    var landed = 0
    pictures.landed = { landed += 1 }
    pictures.hold(for: card, opens: true)
    pictures.release(for: card, standing: true)
    #expect(pictures.areStanding && landed == 1)
    pictures.hold(for: card, opens: false)
    #expect(!pictures.areStanding)
    pictures.release(for: card, standing: false)
    #expect(!pictures.areStanding && landed == 1)
  }

  @Test("a card that goes as another opened in its place, as the device turned, leaves the new one's windows standing")
  func turns() {
    let pictures = WindowPictures()
    let old = UUID()
    let new = UUID()
    pictures.hold(for: old, opens: true)
    pictures.release(for: old, standing: true)
    pictures.hold(for: new, opens: true)
    pictures.hold(for: old, opens: false)
    pictures.release(for: new, standing: true)
    pictures.release(for: old, standing: false)
    #expect(pictures.areStanding)
  }
}
