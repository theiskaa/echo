import SwiftUI

/// The trackpad's first-use card, quiet on glass in the room's free space under or beside the picture, which is the
/// trackpad: the trackpad's symbol and its title, what a thumb does there, and Got It. Only Got It takes a touch: a
/// thumb on the rest of the card slides on the trackpad under it, as the card says. Where the room has no space for it
/// (``TrackpadTipLayout``), its short note stands over the picture's foot, on the control note's chip, with Got It.
struct TrackpadTipCard: View {
  let tip: TrackpadTipState
  let done: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: TrackpadTipLayout.gap) {
      VStack(alignment: .leading, spacing: TrackpadTipLayout.gap) {
        Label(tip.title, systemImage: KeyRowSymbols.trackpadMode)
          .font(Typography.headline)
        Text(tip.words)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .allowsHitTesting(false)
      Button(action: done) {
        Text(tip.done)
          .contentShape(ControlTouch.words)
      }
      .font(Typography.small.weight(.semibold))
      .buttonStyle(.borderless)
      .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .padding(TrackpadTipLayout.padding)
    .frame(maxWidth: TrackpadTipLayout.width, alignment: .leading)
    .background {
      // The glass takes no touch, so a thumb on it moves the pointer.
      Color.clear
        .glassCard(radius: TrackpadTipLayout.corner)
        .allowsHitTesting(false)
    }
  }
}

#if DEBUG
  #Preview("Under an upright phone's picture") {
    TrackpadTipCard(tip: PreviewStates.trackpadTip) {}
      .padding(Spacing.l)
      .background(Palette.page)
  }
#endif
