import SwiftUI

/// Where a text's letters stand as it laid out, to tell which one a finger is on.
struct LettersPlace: Equatable {
  /// The text.
  let text: String
  /// Its lines; nil until it laid out.
  let lines: Text.Layout?
  /// Where they start.
  let origin: CGPoint
  /// The room they show in, as those out of it are cut.
  let room: CGRect

  /// The place of a view's first text.
  ///
  /// - Parameters:
  ///   - text: The text, as it is drawn.
  ///   - layouts: The view's texts as they laid out.
  ///   - view: The view.
  ///   - space: The space its points are in.
  init(_ text: String, _ layouts: [Text.LayoutKey.AnchoredLayout], in view: GeometryProxy, _ space: CoordinateSpace) {
    let room = view.frame(in: space)
    let start = layouts.first.map { view[$0.origin] } ?? .zero
    self.text = text
    lines = layouts.first?.layout
    origin = CGPoint(x: room.minX + start.x, y: room.minY + start.y)
    self.room = room
  }

  /// The letter at a point.
  ///
  /// - Parameter point: The point.
  /// - Returns: The letter, counted from the text's start; nil where none stands.
  func letter(at point: CGPoint) -> Int? {
    let place = CGPoint(x: point.x - origin.x, y: point.y - origin.y)
    guard room.contains(point), let unit = lines?.unit(at: place), unit < text.utf16.count else {
      return nil
    }
    return text[..<text.utf16.index(text.startIndex, offsetBy: unit)].count
  }
}
