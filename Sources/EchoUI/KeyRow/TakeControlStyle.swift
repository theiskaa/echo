import SwiftUI

/// Take Control in the keys row's place: the accent across the room it is offered, a pill as tall as the row's cards,
/// whose press darkens its fill alone as the system's prominent buttons do, and which greys while it can't be used.
struct TakeControlStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(isEnabled ? Colors.onAccent : Colors.secondaryLabel)
      .padding(.horizontal, ControlLayout.largeButtonPadding)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background {
        Capsule()
          .fill(isEnabled ? Color.accentColor : Colors.fill)
          .brightness(configuration.isPressed ? ControlLayout.pressedDarken : 0)
      }
      .contentShape(Capsule())
      .modifier(PointerLight(outline: .capsule))
  }
}
