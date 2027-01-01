import SwiftUI

/// Where the Mac's displays stand on the card of its windows (``WindowCardLayout``): at its foot, as many to a line as
/// their names leave room for while a line of windows still shows over them, or beside its title on a card along a
/// sideways picture's foot, where they have the room. Pure.
struct WindowCardDisplays: Equatable {
  // How wide a display stands beside the title, where its name needs no more: two with room round them on a 17 Pro.
  // Chosen by eye.
  private static let titled: CGFloat = 168
  // How far a display's name shrinks on a card along a picture's foot before the displays leave the title's line, or
  // share one under the windows no more, which covers more of the picture. Chosen by eye: on an SE two need it at 0.97.
  private static let nameShrinks: CGFloat = 0.75

  /// Their places in their order, line by line at the card's foot.
  let lines: [Range<Int>]
  /// Whether they stand beside the title instead.
  let isTitled: Bool
  /// How wide each is.
  let width: CGFloat
  /// What is left for the windows over them.
  let left: CGFloat

  /// Lays them out.
  ///
  /// - Parameters:
  ///   - count: How many there are.
  ///   - grid: How the windows share a line.
  ///   - pill: The width the longest of their names needs; zero until it is measured.
  ///   - heading: The title's width; zero until it is measured.
  ///   - lies: Whether the card lies along a picture's foot.
  ///   - room: The room under the title, for them and the windows.
  ///   - first: How tall the first line of windows stands.
  ///   - side: How tall a display is.
  init(
    _ count: Int,
    on grid: WindowCardGrid,
    pill: CGFloat,
    heading: CGFloat,
    lies: Bool,
    room: CGFloat,
    first: CGFloat,
    side: CGFloat
  ) {
    // A display's share of the title's line, between the title and the two circles at its end.
    let free = grid.inside - heading - ControlLayout.miniButton * 2 - ControlLayout.miniGap * 3
    let beside = (free + WindowCardLayout.titledGap) / CGFloat(max(count, 1)) - WindowCardLayout.titledGap
    // The least a display takes across: its name whole, or along a picture's foot a little smaller.
    let narrowest = lies ? pill * Self.nameShrinks : pill
    isTitled = lies && count > .zero && beside >= narrowest
    let places = isTitled ? .zero : count
    func rows(_ across: Int) -> [Range<Int>] {
      stride(from: .zero, to: places, by: across)
        .map { $0..<min($0 + across, places) }
    }
    func left(_ across: Int) -> CGFloat {
      max(room - CGFloat(rows(across).count) * side, .zero)
    }
    let counts = 1...(lies ? max(count, 1) : grid.wide)
    let fits = counts.last { grid.share($0) >= narrowest } ?? 1
    // Fewer to a line only while a line of windows still shows over them.
    let across = left(fits) >= first ? fits : counts.upperBound
    width = isTitled ? min(max(Self.titled, pill), beside) : grid.share(across)
    lines = rows(across)
    self.left = left(across)
  }
}
