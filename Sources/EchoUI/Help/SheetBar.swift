import SwiftUI

/// The bar at the top of a sheet on iOS: the sheet's title in its middle, and at its trailing side the round button
/// that closes it, the ✕ of the system's plain glass that closes Settings and a visit too, so leaving looks the same
/// everywhere and is never the brightest thing in a sheet. Esc on a keyboard presses it. The title wraps in the room
/// left between the two sides, and the button stays whole. VoiceOver reads the title first. It is iOS's own, and not
/// the system's bar, because that one comes with a navigation stack, which asks for the same height whatever it
/// holds: a sheet as tall as what it holds then opens at a bar's height and grows. With this bar the sheet's height is
/// known before it shows. The Mac has no sheet with a bar: its Settings is a window.
struct SheetBar: View {
  let title: String
  /// What VoiceOver calls the button that closes it; nil for a bar with its title alone, where the sheet has its way
  /// out elsewhere.
  let leave: String?
  let close: () -> Void

  var body: some View {
    HStack(spacing: Spacing.s) {
      // As wide as the button, so the title stands in the sheet's middle and not in the middle of what is left.
      Color.clear
        .frame(width: ControlLayout.closeButton, height: ControlLayout.closeButton)
      Text(title)
        .font(Typography.headline)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(.isHeader)
        .accessibilitySortPriority(1)
      button
    }
    .padding(SheetLayout.sheetBarInset)
  }

  @ViewBuilder private var button: some View {
    if let leave {
      Button(action: close) {
        Label(leave, systemImage: MobileBarLayout.leaveSymbol)
          .labelStyle(.iconOnly)
          .font(Typography.sheetClose)
          // The colour itself, as a button's label draws the primary style in its tint.
          .foregroundStyle(Color.primary)
          .frame(width: ControlLayout.closeButton, height: ControlLayout.closeButton)
          .contentShape(.circle)
      }
      .buttonStyle(.plain)
      // Glass of its own, not the system's glass button, which stands wider than the size it is given.
      .glassEffect(.regular.interactive(), in: .circle)
      .keyboardShortcut(.cancelAction)
      .accessibilityShowsLargeContentViewer()
    } else {
      Color.clear
        .frame(width: ControlLayout.closeButton, height: ControlLayout.closeButton)
    }
  }
}

#if DEBUG
  #Preview("In a sheet, light and dark") {
    LightAndDark {
      SheetBar(title: PreviewStates.gestures.title, leave: PreviewStates.gestures.close) {}
        .frame(width: SettingsLayout.column)
        .background(Colors.page)
    }
  }

  #Preview("Narrow, the title on more than one line, and with no way out of its own") {
    VStack {
      SheetBar(title: PreviewStates.gestures.title, leave: PreviewStates.gestures.close) {}
      SheetBar(title: PreviewStates.gestures.title, leave: nil) {}
    }
    .frame(width: 160)
    .background(Colors.page)
  }
#endif
