import SwiftUI

/// What a pane of glass in the keys row's place holds, and what opened over the row, fading on its own time as the bar
/// and the row give way to each other (``KeyRowSwap``): the glass, the one's and then the other's, would draw the two
/// through each other for as long as it takes to turn.
struct KeyRowSwapFade: ViewModifier {
  /// Whether it is left to the glass, as Actions is where it leads the row too, which both then have in one place.
  var stays = false
  @Environment(\.rowCardsShow) private var shows

  func body(content: Content) -> some View {
    content
      .compositingGroup()
      .opacity(shows || stays ? 1 : 0)
      .animation(shows ? Motion.swapMeets : Motion.swapGoing, value: shows)
  }
}
