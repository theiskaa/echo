import SwiftUI

/// What stands under the picture while the person watches a Mac they may control, where the thumb already is: in the
/// room under the picture, on its surface, the eye, "Watching Studio", that touches stay here, and Take Control; where
/// that room has no space for it, as on a phone held sideways, the title and Take Control in a glass pill over the
/// picture's foot. Take Control shows the control shortcut beside its words once a hardware keyboard was used. Only
/// Take Control takes a touch. The pill is as wide as its words and button take, up to the room it is offered, where
/// the title gives way first, so Take Control is never cut.
struct WatchingCard: View {
  /// Where the card stands.
  enum Look: Equatable {
    /// In the room under the picture, on its surface.
    case room
    /// In a glass pill over the picture's foot.
    case pill
  }

  let card: WatchingCardState
  let look: Look
  let take: () -> Void

  var body: some View {
    switch look {
    case .room:
      ViewThatFits(in: .vertical) {
        whole
        button
      }
      .padding(WatchingCardLayout.padding)
    case .pill:
      HStack(spacing: WatchingCardLayout.pillGap) {
        Text(card.title)
          .font(Typography.name)
          .lineLimit(1)
          .allowsHitTesting(false)
        Button(action: take) {
          label
            .lineLimit(1)
        }
        .buttonStyle(.capsule(.primary, .small))
        .fixedSize()
      }
      .padding(.leading, WatchingCardLayout.pillLead)
      .padding(WatchingCardLayout.pillPadding)
      .glassEffect(.regular, in: .capsule)
      .padding(.horizontal, WatchingCardLayout.pillInset)
    }
  }

  // The eye, the title, the line and Take Control, centred.
  private var whole: some View {
    VStack(spacing: WatchingCardLayout.gap) {
      Image(systemName: Self.symbol)
        .font(Typography.headline)
        .foregroundStyle(.secondary)
      Text(card.title)
        .font(Typography.homeName)
      Text(card.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      button
        .padding(.top, WatchingCardLayout.buttonGap)
    }
    .multilineTextAlignment(.center)
  }

  private var button: some View {
    Button(action: take) {
      label
    }
    .buttonStyle(.capsule(.primary, .page, width: WatchingCardLayout.button))
  }

  private var label: some View {
    HStack(spacing: Spacing.s) {
      Label(card.take, systemImage: Self.takeSymbol)
      if let keys = card.keys {
        Text(keys)
          .foregroundStyle(Palette.onAccent.opacity(WatchingCardLayout.keysInk))
      }
    }
  }

  // The eye, as the bar's button shows watching.
  private static let symbol = "eye"
  // The pointer, as the bar's button shows controlling.
  private static let takeSymbol = "cursorarrow"
}

#if DEBUG
  #Preview("In the room and as a pill, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        WatchingCard(card: PreviewStates.watchingCard, look: .room) {}
          .frame(width: PreviewStates.phoneWidth)
          .background(TrackpadSurface(presses: .zero))
        WatchingCard(card: PreviewStates.watchingCard, look: .pill) {}
      }
      .padding()
      .background(Palette.page)
    }
  }
#endif
