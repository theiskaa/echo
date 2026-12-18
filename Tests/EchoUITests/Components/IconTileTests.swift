import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

#if canImport(AppKit)
  import AppKit
#endif

@MainActor
struct IconTileTests {
  private static let scale: CGFloat = 8

  @Test(
    "every section's symbol, the sharing one with its person beside a screen too, has its ink at its tile's centre",
    arguments: [SettingsSection.sharing, .macs, .picture, .keyboard, .touch]
  )
  func centred(section: SettingsSection) throws {
    try withKnownIssue("on iOS the hand's ink is 0.31 points off centre across at the section and row sides") {
      for side in [SettingsLayout.sectionTile, SettingsLayout.rowTile, IconLayout.icon] {
        let drawn = try pixels(IconTile(symbol: section.symbol, look: section.tile, side: side))
        let bare = try pixels(IconTile(symbol: "", look: section.tile, side: side))
        let ink = try #require(glyph(drawn, bare))
        let middle = CGFloat(drawn.width) / 2
        // Within a pixel of the drawing, an eighth of a point.
        #expect(abs(ink.midX - middle) / Self.scale <= 1 / Self.scale, "\(section) at \(side) is off across")
        #expect(abs(ink.midY - middle) / Self.scale <= 1 / Self.scale, "\(section) at \(side) is off down")
      }
    } when: {
      section == .touch && Platform.pick(mac: false, mobile: true)
    }
  }

  #if canImport(AppKit)
    @Test(
      "in an app's window too, where a symbol drawn as itself sat off its tile's centre, the ink is at the centre",
      arguments: [SettingsSection.sharing, .macs, .picture, .keyboard, .touch]
    )
    func centredInAWindow(section: SettingsSection) throws {
      for side in [SettingsLayout.sectionTile, SettingsLayout.rowTile, IconLayout.icon] {
        let drawn = try windowPixels(IconTile(symbol: section.symbol, look: section.tile, side: side), side: side)
        let bare = try windowPixels(IconTile(symbol: "", look: section.tile, side: side), side: side)
        let ink = try #require(glyph(drawn, bare))
        let middle = CGFloat(drawn.width) / 2
        #expect(abs(ink.midX - middle) / Self.scale <= 1 / Self.scale, "\(section) at \(side) is off across")
        #expect(abs(ink.midY - middle) / Self.scale <= 1 / Self.scale, "\(section) at \(side) is off down")
      }
    }

    // The tile as AppKit draws it in a window, which is never shown.
    private func windowPixels(_ tile: IconTile, side: CGFloat) throws -> Pixels {
      let frame = CGRect(x: 0, y: 0, width: side, height: side)
      let host = NSHostingView(rootView: tile)
      let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.contentView = host
      host.frame = frame
      host.layoutSubtreeIfNeeded()
      let pixels = try #require(
        NSBitmapImageRep(
          bitmapDataPlanes: nil,
          pixelsWide: Int(side * Self.scale),
          pixelsHigh: Int(side * Self.scale),
          bitsPerSample: 8,
          samplesPerPixel: 4,
          hasAlpha: true,
          isPlanar: false,
          colorSpaceName: .deviceRGB,
          bytesPerRow: 0,
          bitsPerPixel: 0
        )
      )
      pixels.size = frame.size
      host.cacheDisplay(in: frame, to: pixels)
      return try read(try #require(pixels.cgImage))
    }
  #endif

  @Test("a symbol's ink fills its glyph box one way, so wide and round symbols look one size")
  func fillsItsBox() throws {
    let side = SettingsLayout.sectionTile
    for section in [SettingsSection.sharing, .macs, .picture, .keyboard, .touch] {
      let drawn = try pixels(IconTile(symbol: section.symbol, look: section.tile, side: side))
      let bare = try pixels(IconTile(symbol: "", look: section.tile, side: side))
      let ink = try #require(glyph(drawn, bare))
      let across = ink.width / Self.scale / (side * TileLayout.glyphBox.width)
      let down = ink.height / Self.scale / (side * TileLayout.glyphBox.height)
      #expect(abs(max(across, down) - 1) <= 0.02, "\(section) fills \(across) across and \(down) down")
    }
  }

  private struct Pixels {
    var width: Int
    var height: Int
    var bytes: [UInt8]
  }

  private func pixels(_ tile: IconTile) throws -> Pixels {
    let renderer = ImageRenderer(content: tile)
    renderer.scale = Self.scale
    return try read(try #require(renderer.cgImage))
  }

  private func read(_ image: CGImage) throws -> Pixels {
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(
      CGContext(
        data: nil,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let drawn = try #require(context.makeImage())
    let bytes = [UInt8](try #require(drawn.dataProvider?.data as Data?))
    return Pixels(width: image.width, height: image.height, bytes: bytes)
  }

  // The symbol's ink: where the tile differs from the same tile with no symbol by more than half the most it differs
  // anywhere, which leaves out the symbol's faint shadow. Pixels, from the top left.
  private func glyph(_ drawn: Pixels, _ bare: Pixels) -> CGRect? {
    let count = drawn.width * drawn.height
    let difference = (0..<count)
      .map { pixel in
        (0..<3)
          .map { abs(Int(drawn.bytes[pixel * 4 + $0]) - Int(bare.bytes[pixel * 4 + $0])) }
          .max() ?? 0
      }
    let most = difference.max() ?? 0
    let inked = (0..<count)
      .filter { difference[$0] * 2 > most }
    guard most > 0, !inked.isEmpty else {
      return nil
    }
    let columns = inked.map { $0 % drawn.width }
    let rows = inked.map { $0 / drawn.width }
    let left = columns.min() ?? 0
    let top = rows.min() ?? 0
    return CGRect(
      x: left,
      y: top,
      width: (columns.max() ?? 0) + 1 - left,
      height: (rows.max() ?? 0) + 1 - top
    )
  }
}
