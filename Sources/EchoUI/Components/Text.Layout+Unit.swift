import SwiftUI

extension Text.Layout {
  /// The letter at a point, its line reaching down to the next one's.
  ///
  /// - Parameter point: The point, from the text's corner.
  /// - Returns: The letter's place in the text, in UTF-16 units; nil where none stands.
  func unit(at point: CGPoint) -> Int? {
    let letters = flatMap(\.self)
      .flatMap(\.characterIndices)
    guard let first = letters.min(), let last, point.y < last.typographicBounds.rect.maxY else {
      return nil
    }
    let line = self.last { $0.typographicBounds.rect.minY <= point.y }
    let letter = line?
      .flatMap(\.self)
      .first { slice in
        let sides = slice.typographicBounds.rect
        return sides.minX <= point.x && point.x < sides.maxX
      }
    return letter?.characterIndices.min()
      .map { first.distance(to: $0) }
  }
}
