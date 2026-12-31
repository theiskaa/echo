import SwiftUI

/// One of the Mac's displays at the foot of the card of its windows: its name in a pill, checked and tinted while it is
/// the one shown.
struct WindowCardDisplay: View {
  let display: DisplayChoice
  let isShown: Bool
  let show: () -> Void

  var body: some View {
    Button(action: show) {
      Self.pill(display, isShown: isShown)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isShown ? Colors.paletteTint : Colors.fill, in: Capsule())
        .padding(.vertical, WindowCardLayout.displayInset)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isShown ? .isSelected : [])
  }

  /// What stands in a pill, as wide as it needs.
  ///
  /// - Parameters:
  ///   - display: The display.
  ///   - isShown: Whether it has the check.
  /// - Returns: Its name, and the check.
  static func pill(_ display: DisplayChoice, isShown: Bool) -> some View {
    HStack(spacing: Spacing.s) {
      Text(display.name)
        .font(Typography.rowLastCommand)
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
      if isShown {
        Image(systemName: Self.check)
          .font(Typography.miniButton)
          .foregroundStyle(Color.accentColor)
          .accessibilityHidden(true)
      }
    }
    .padding(.horizontal, Spacing.s)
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
