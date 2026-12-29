import SwiftUI

/// The shape of a card's glass as it moves between the card and what a talk stands there (``TalkCard``): each edge on a
/// line of its own from one to the other, so a card narrows, widens or slides, and the corners stay round. It may lie
/// outside the card, whose own place never changes.
struct TalkGlass: Shape {
  /// Where the talk's piece stands, from the card's corner; nil where it takes the whole card.
  let place: CGRect?
  /// The corners' radius.
  let radius: CGFloat
  /// How far it has moved, from 0 at the card to 1 at the piece.
  var moved: CGFloat

  var animatableData: CGFloat {
    get { moved }
    set { moved = newValue }
  }

  func path(in rect: CGRect) -> Path {
    RoundedRectangle(cornerRadius: radius)
      .path(in: stand(in: rect))
  }

  /// Where it stands.
  ///
  /// - Parameter rect: The card.
  /// - Returns: The glass's frame.
  func stand(in rect: CGRect) -> CGRect {
    guard let place else {
      return rect
    }
    func between(_ from: CGFloat, _ to: CGFloat) -> CGFloat {
      from + (to - from) * moved
    }
    let start = between(rect.minX, rect.minX + place.minX)
    let top = between(rect.minY, rect.minY + place.minY)
    return CGRect(
      x: start,
      y: top,
      width: between(rect.maxX, rect.minX + place.maxX) - start,
      height: between(rect.maxY, rect.minY + place.maxY) - top
    )
  }
}
