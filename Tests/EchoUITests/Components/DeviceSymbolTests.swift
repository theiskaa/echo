import EchoModel
import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct DeviceSymbolTests {
  @Test("every device draws something in a row, as a figure and on an icon's tile", arguments: MacIcon.allCases)
  func drawn(icon: MacIcon) throws {
    let box = CGSize(width: 40, height: 40)
    #expect(try hasInk(DeviceSymbol(name: icon.symbol)))
    #expect(try hasInk(DeviceSymbol.figure(icon.symbol, fitting: box)))
    #expect(try hasInk(DeviceSymbol.menuImage(icon.symbol)))
    #expect(TileGlyph.ink(of: icon.symbol, in: box) != nil)
  }

  private func hasInk(_ view: some View) throws -> Bool {
    let image = try #require(ImageRenderer(content: view.foregroundStyle(Color.black)).cgImage)
    let pixels = try #require(image.dataProvider?.data as Data?)
    return SymbolInk.bounds(
      of: [UInt8](pixels),
      bytesPerRow: image.bytesPerRow,
      bytesPerPixel: image.bitsPerPixel / UInt8.bitWidth
    ) != nil
  }
}
