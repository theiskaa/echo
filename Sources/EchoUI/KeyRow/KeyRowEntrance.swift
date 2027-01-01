import SwiftUI

/// The keys row coming and going: it rises into its place from under the room's foot as it fades in, and sinks back
/// as it fades out, on ``Motion/slide``, the curve and time the picture's card takes to make way for it, and by as far
/// as the card's foot moves, so the two travel as one. With Reduce Motion it only fades.
struct KeyRowEntrance: Transition {
  /// Whether it travels; it only fades otherwise.
  let travels: Bool
  /// Whether it gives way to the same keys at full screen's sides, and they to it: it is seen only once they are gone
  /// and gone before they are seen, while it still moves with the keyboard it stands on.
  var givesWay = false

  func body(content: Content, phase: TransitionPhase) -> some View {
    let away = travels && !phase.isIdentity
    return
      content
      .opacity(phase.isIdentity || givesWay ? 1 : 0)
      .modifier(PlaceFade(shows: phase.isIdentity || !givesWay))
      .visualEffect { row, room in
        row.offset(y: away ? room.size.height + PictureRoom.gap : 0)
      }
  }

  /// The row's coming and going with their own timing, whatever the change around them animates with.
  ///
  /// - Parameter reduceMotion: Whether Reduce Motion is on.
  /// - Returns: The transition.
  static func rising(reduceMotion: Bool) -> some Transition {
    KeyRowEntrance(travels: !reduceMotion)
      .animation(reduceMotion ? Motion.reduced : Motion.slide)
  }
}
