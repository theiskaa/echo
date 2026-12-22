import SwiftUI

/// Where a visit's note stands in its room, the Mac's card or a page on iOS (``NoteLayout``): its words begin at one
/// height, the middle of the room, above the page's lift on iOS, whatever stands under them or at the page's foot, so
/// the figure over them and the title keep their place as connecting gives way to a wait or to how it ended, with its
/// buttons, and as Try Again brings connecting back.
/// Only where what is under the words wouldn't fit under them there does the note rise, as little as brings its foot
/// into the room, and never past the room's top; a note taller than its room starts at the top and scrolls. Pure.
struct NoteStand: Equatable {
  /// How far down the room the figure's begins.
  let top: CGFloat
  /// The note's height: the room's, or its own where that is more.
  let height: CGFloat

  /// Where the note stands in a room.
  ///
  /// - Parameters:
  ///   - room: The room's height.
  ///   - figure: The figure's room over the words, with the gap under it.
  ///   - words: The words and all that stands under them.
  ///   - foot: What stands at the page's foot, with the gap over it; zero for nothing.
  /// - Returns: The note's place.
  static func place(room: CGFloat, figure: CGFloat, words: CGFloat, foot: CGFloat = .zero) -> NoteStand {
    let steady = (room - ViewerLayout.noteLift) / 2
    let start = max(figure, min(steady, room - foot - words))
    return NoteStand(top: start - figure, height: max(room, start + words + foot))
  }
}
