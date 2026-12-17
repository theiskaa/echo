import SwiftUI

/// A key of the row dimmed as the person watches (``KeyRowState/waits(_:)``): drawn dimmed and taking no press, while a
/// tap on it, or VoiceOver's, sends ``KeyRowEvent/watchingPress(_:)``, so the tip says how its keys go; VoiceOver reads
/// it with the hint to take control. Any other key is left as it is.
struct KeyRowWaitsForControl: ViewModifier {
  let state: KeyRowState
  let key: KeyRowKey
  let send: (KeyRowEvent) -> Void

  func body(content: Content) -> some View {
    content
      .disabled(waits)
      .opacity(waits ? ControlLayout.disabled : 1)
      .accessibilityHidden(waits)
      .overlay {
        if waits {
          Color.clear
            .contentShape(Rectangle())
            .onTapGesture { send(.watchingPress(key)) }
            .accessibilityElement()
            .accessibilityLabel(state.cap(for: key)?.name ?? "")
            .accessibilityHint(state.watching ?? "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { send(.watchingPress(key)) }
        }
      }
  }

  private var waits: Bool {
    state.waits(key)
  }
}
