import SwiftUI

/// On, where a permission is allowed: a capsule on a green wash that deepens under the pointer, and a little smaller
/// while it is held.
struct OnCapsuleStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    Face(configuration: configuration)
  }

  private struct Face: View {
    let configuration: ButtonStyleConfiguration
    @State private var isHovered = false

    var body: some View {
      configuration.label
        .font(Typography.small)
        .padding(.horizontal, SettingsLayout.onInset)
        .frame(height: SettingsLayout.onHeight)
        .background(isHovered || configuration.isPressed ? Colors.onHeld : Colors.onSoft, in: Capsule())
        .contentShape(Capsule())
        .onHover { isHovered = $0 }
        .modifier(HeldScale(isHeld: configuration.isPressed))
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      Button(PreviewStates.permissionOn) {}
        .buttonStyle(OnCapsuleStyle())
        .padding()
    }
  }
#endif
