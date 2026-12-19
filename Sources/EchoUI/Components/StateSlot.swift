import SwiftUI

/// One place for what changes with a state, as a row's end that spins while its Mac opens and holds the info button's
/// room after: what each state shows stands in the same frame, aligned as asked, and one gives way to the next in it,
/// the old fading out as the new fades in, on one move (``Motion/stateChange``); with Reduce Motion they only fade.
struct StateSlot<Value: Hashable, Content: View>: View {
  /// The state, whose change is one giving way to the next.
  let value: Value
  /// Where what shows stands in the slot.
  var alignment = Alignment.center
  /// What the slot shows for a state.
  @ViewBuilder let content: (Value) -> Content
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: alignment) {
      content(value)
        .id(value)
        .transition(.opacity)
    }
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: value)
  }
}

#if DEBUG
  #Preview("A spinner, then the room it held, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([true, false], id: \.self) { busy in
          StateSlot(value: busy) { busy in
            if busy {
              ProgressView()
            } else {
              Image(systemName: "info.circle")
            }
          }
          .frame(width: HomeLayout.info, height: HomeLayout.info)
        }
      }
      .padding(Spacing.l)
    }
  }
#endif
