import SwiftUI

/// A Mac on the home on iOS as one wide button, which lights under a press or as the row chosen (``PillRowStyle``). A
/// touch that moves past a tap's reach (``HomeLayout/tapReach``) taps nothing: a flick sideways, which scrolls nothing,
/// would count as a tap as the finger lifts still on the row. The row lets go of it there, its light with it, as of a
/// touch that scrolls.
struct HomeRowButton<Label: View, Outline: InsettableShape>: View {
  /// Whether it is the row chosen, its page beside the list.
  var isChosen = false
  /// The shape of what lights under it.
  let outline: Outline
  let tap: () -> Void
  @ViewBuilder let label: Label
  // Whether the touch on it went past a tap's reach, until it lifts.
  @GestureState private var isSwept = false

  var body: some View {
    Button(action: tap) {
      // Only the press goes: what the row draws, a capsule's look with it, never shows it turned off.
      label
        .environment(\.isEnabled, true)
    }
    .buttonStyle(PillRowStyle(isSelected: isChosen, outline: outline))
    // Turned off, a button lets go of the touch on it.
    .disabled(isSwept)
    .simultaneousGesture(sweep)
  }

  private var sweep: some Gesture {
    DragGesture(minimumDistance: HomeLayout.tapReach)
      .updating($isSwept) { _, isSwept, _ in
        isSwept = true
      }
  }
}

#if DEBUG
  #Preview("At rest and chosen, light and dark") {
    LightAndDark {
      VStack(spacing: MainLayout.rowGap) {
        ForEach([false, true], id: \.self) { chosen in
          HomeRowButton(isChosen: chosen, outline: RoundedRectangle(cornerRadius: HomeLayout.rowCorner)) {
          } label: {
            Text(PreviewStates.homeStudio.summary.name)
              .padding(.horizontal, HomeLayout.cardInset)
              .frame(maxWidth: .infinity, minHeight: HomeLayout.row, alignment: .leading)
          }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listCard)
    }
  }
#endif
