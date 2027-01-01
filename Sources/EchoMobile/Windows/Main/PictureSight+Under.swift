import CoreGraphics
import EchoViewer

extension PictureSight {
  /// How much of a visit's picture can be seen in the window, whose scene is active.
  ///
  /// - Parameters:
  ///   - sheet: Where a sheet stands in the window; nil with none, or as it starts to go.
  ///   - picture: Where what shows of the picture stands in the window; nil while it is in none.
  ///   - replaced: Whether the list of Macs or another page has the picture's place, where the list's card may show a
  ///     still of it.
  /// - Returns: Nothing of it under a sheet over all of it, the card's still at most while it is replaced, and the
  ///   picture otherwise, as under a sheet that leaves any of it in sight.
  nonisolated static func under(sheet: CGRect?, picture: CGRect?, replaced: Bool) -> PictureSight {
    if let sheet, replaced || picture.map(sheet.contains) ?? false {
      return .unseen
    }
    return replaced ? .still : .seen
  }
}
