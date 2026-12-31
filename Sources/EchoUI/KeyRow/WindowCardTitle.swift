import SwiftUI

/// The title of the card of the Mac's windows, its menu and its Close, apart from the card so that VoiceOver going to
/// the title as it opens draws nothing else again.
struct WindowCardTitle: View {
  let state: WindowCardState
  /// A key's height, as scaled.
  let key: CGFloat
  let send: (KeyRowEvent) -> Void
  @AccessibilityFocusState private var isRead: Bool

  var body: some View {
    HStack(spacing: ControlLayout.miniGap) {
      Text(state.title)
        .font(Typography.windowCardTitle)
        .lineLimit(1)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($isRead)
      Spacer(minLength: .zero)
      WindowCardMenu(state: state, send: send)
      Button {
        send(.windows(.close))
      } label: {
        Label(state.close, systemImage: KeyRowSymbols.close)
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
  #Preview("Over the windows") {
    WindowCardTitle(state: PreviewStates.windowCard, key: KeyRowLayout.key) { _ in }
      .frame(width: PreviewStates.phoneWidth)
  }
#endif
