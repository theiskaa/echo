import CoreImage
import CoreImage.CIFilterBuiltins
import EchoUI
import Foundation

extension QRModules {
  /// The QR code that holds `text`, at level Q, which restores a quarter of it: enough for the clear circle the view
  /// draws Echo's mark in and a glare or a moiré over a tenth of it besides. Its modules alone, with no quiet zone, as
  /// the view draws its own. Made off the main actor: on an M5 Pro the first of a launch takes 41 to 85 ms, and each
  /// after it 9 to 10.
  ///
  /// - Parameter text: What the code holds.
  /// - Returns: The code, or nil when Core Image can't make it.
  @concurrent static func make(_ text: String) async -> QRModules? {
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data(text.utf8)
    filter.correctionLevel = "Q"
    // Core Image draws one pixel a module. Read from a picture of them, whose rows run from the top as the code's do.
    let context = CIContext(options: [.useSoftwareRenderer: true])
    guard let image = filter.outputImage,
      let picture = context.createCGImage(image, from: image.extent),
      let pixels = picture.dataProvider?.data as Data?
    else {
      return nil
    }
    let step = picture.bitsPerPixel / bitsPerByte
    let columns = 0..<picture.width
    let lines = 0..<picture.height
    let dark = lines.map { row in
      columns.map { column in pixels[row * picture.bytesPerRow + column * step] < midGrey }
    }
    // Core Image leaves a quiet zone around the modules, and a code's first module, a corner of its top left mark, is
    // dark: the rows and columns before it are cut from every side.
    guard let quiet = dark.firstIndex(where: { $0.contains(true) }) else {
      return nil
    }
    let inside = quiet..<(picture.width - quiet)
    let rows = dark.dropFirst(quiet)
      .dropLast(quiet)
      .map { $0[inside] }
    return QRModules(side: rows.count, dark: rows.flatMap { Array($0) })
  }

  private nonisolated static let bitsPerByte = 8
  private nonisolated static let midGrey: UInt8 = 128
}
