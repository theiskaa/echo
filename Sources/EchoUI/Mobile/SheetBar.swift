import SwiftUI

/// The bar at the top of a sheet on iOS: the sheet's title in its middle, and at its trailing side the button that
/// closes it. The button is the sheet's default one, which a keyboard's Return presses when no field takes the key.
/// Where the two don't fit so, as when the person's text is large or the sheet narrow, the title takes the room left
/// beside the button and wraps, and the button stays whole. VoiceOver reads the title first. It is iOS's own, and not
/// the system's bar, because that one comes with a navigation stack, which asks for the same height whatever it
/// holds: a sheet as tall as what it holds then opens at a bar's height and grows. With this bar the sheet's height is
/// known before it shows. The Mac has no sheet with a bar: its Settings is a window.
struct SheetBar: View {
  let title: String
  /// The button's word, such as "Done".
  let done: String
  let close: () -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: Spacing.s) {
        // As wide as the button, so the title stands in the sheet's middle and not in the middle of what is left.
        button
          .hidden()
        heading
          .frame(maxWidth: .infinity)
        button
          .keyboardShortcut(.defaultAction)
      }
      HStack(spacing: Spacing.s) {
        heading
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity)
        button
          .keyboardShortcut(.defaultAction)
      }
    }
    .multilineTextAlignment(.center)
    .padding(MobileLayout.sheetBarInset)
  }

  private var heading: some View {
    Text(title)
      .font(Typography.headline)
      .accessibilityAddTraits(.isHeader)
      .accessibilitySortPriority(1)
  }

  private var button: some View {
    Button(done, action: close)
      .buttonStyle(.capsule(.primary, .small))
      .fixedSize()
  }
}

#if DEBUG
  #Preview("In a sheet") {
    SheetBar(title: PreviewStates.mobileSettings.title, done: PreviewStates.mobileSettings.done) {}
      .frame(width: SettingsLayout.column)
      .background(Palette.page)
  }

  #Preview("Too narrow for the title in its middle, dark") {
    SheetBar(title: PreviewStates.mobileSettings.title, done: PreviewStates.mobileSettings.done) {}
      .frame(width: 160)
      .background(Palette.page)
      .preferredColorScheme(.dark)
  }
#endif
