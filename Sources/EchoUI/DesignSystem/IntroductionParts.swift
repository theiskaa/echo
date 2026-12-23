import SwiftUI

/// What an introduction page has to place, and how tall each part draws in the width its room gives it.
struct IntroductionParts: Equatable, Sendable {
  /// Where the page wants the mark.
  var mark: IntroductionFrameState.Mark
  /// Whether it is the welcome, whose title is larger and which has nothing between its words and the foot.
  var isWelcome: Bool
  /// Whether its middle is two cards, which stand beside each other where the room is wide.
  var inHalves: Bool
  /// Whether Back stands in its corner.
  var hasBack: Bool
  /// Whether the main button has words under it.
  var hasQuiet: Bool
  /// How tall the title is, and the line under it.
  var title: CGFloat
  var line: CGFloat
  /// How tall the middle is, with its picture and the note under it; 0 for none.
  var middle: CGFloat
  /// How tall the foot is.
  var foot: CGFloat
}
