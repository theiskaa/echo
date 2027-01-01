import SwiftUI

/// The title of a card on the keys, the panel of the Mac's commands or the card of its windows, what the card has
/// between them, and its Close: apart from the card so that VoiceOver going to the title as it opens draws nothing
/// else again.
struct DrawerTitle<Between: View>: View {
  let title: String
  /// "Close".
  let close: String
  /// A key's height, as scaled.
  let key: CGFloat
  let shut: () -> Void
  /// What stands between the two, which takes all the room there.
  @ViewBuilder let between: Between
  @AccessibilityFocusState private var isRead: Bool

  var body: some View {
    HStack(spacing: ControlLayout.miniGap) {
      Text(title)
        .font(Typography.drawerTitle)
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($isRead)
      between
      Button(action: shut) {
        Label(close, systemImage: KeyRowSymbols.close)
          .labelStyle(.iconOnly)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .buttonStyle(.circle(.quiet, .mini))
    }
    .frame(height: KeyRowFit.key(key))
    .padding(WindowCardLayout.titlePadding)
    .task {
      isRead = true
    }
  }
}

#if DEBUG
  #Preview("Over the windows and over the commands") {
    VStack {
      DrawerTitle(title: "Windows", close: "Close", key: KeyRowLayout.key) {
      } between: {
        Spacer(minLength: .zero)
        WindowCardMenu(state: PreviewStates.windowCard) { _ in }
      }
      DrawerTitle(title: "Commands", close: "Close", key: KeyRowLayout.key) {
      } between: {
        Spacer(minLength: .zero)
      }
    }
    .frame(width: PreviewStates.phoneWidth)
  }
#endif
