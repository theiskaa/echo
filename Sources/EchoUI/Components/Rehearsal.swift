import SwiftUI

/// Draws a view once, unseen, a moment after what it stands behind came, then lets it go: a view's first drawing holds
/// the screen while the system readies its types, long enough that the animation it comes with is over before any of it
/// is seen. Measured on an iPhone 17 Pro's simulator, debug build: taking control held it 217 ms the first time and
/// 50 ms after, and 52 to 91 ms the first time once rehearsed.
struct Rehearsal<Unseen: View>: ViewModifier {
  /// How long it waits, so it never slows what is coming.
  let wait: Wait
  @ViewBuilder let unseen: Unseen
  @State private var draws = false

  func body(content: Content) -> some View {
    content
      .background {
        if draws {
          // Gone once it was drawn, or found empty.
          ZStack { unseen }
            .hidden()
            .task { draws = false }
        }
      }
      .task {
        draws = await wait.lasts()
      }
  }
}
