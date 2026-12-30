import SwiftUI

/// One of the Mac's displays at the foot of the card of its windows: its name, checked while it is the one shown.
struct WindowCardDisplay: View {
  let display: DisplayChoice
  let isShown: Bool
  let show: () -> Void

  var body: some View {
    Button(action: show) {
      HStack(spacing: Spacing.s) {
        Text(display.name)
          .font(Typography.rowLastCommand)
          .lineLimit(1)
        if isShown {
          Image(systemName: Self.check)
            .font(Typography.rowCommandsTitle)
            .foregroundStyle(Color.accentColor)
            .accessibilityHidden(true)
        }
        Spacer(minLength: .zero)
      }
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isShown ? .isSelected : [])
  }

  private static let check = "checkmark"
}

#if DEBUG
  #Preview("The one shown, and another") {
    HStack {
      ForEach(PreviewStates.windowCard.displays) { display in
        WindowCardDisplay(display: display, isShown: display.id == PreviewStates.windowCard.shownDisplay) {}
      }
    }
    .frame(height: KeyRowLayout.key)
    .padding()
  }
#endif
