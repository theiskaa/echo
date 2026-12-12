import SwiftUI

/// The trackpad's first-use tip as a short note over the picture's foot, where the room around the picture has no
/// space for its card: the note on the control note's chip, and Got It in the accent, which alone takes a touch.
struct TrackpadTipNote: View {
  let tip: TrackpadTipState
  let done: () -> Void

  var body: some View {
    OverlayChip(height: ControlLayout.noteChip, corner: KeyRowLayout.tipCorner) {
      Text(tip.note)
        .font(Typography.small)
        .fixedSize(horizontal: false, vertical: true)
        .allowsHitTesting(false)
      Button(action: done) {
        Text(tip.done)
          .contentShape(ControlTouch.mark)
      }
      .font(Typography.small.weight(.semibold))
      .foregroundStyle(Color.accentColor)
      .buttonStyle(.plain)
      .fixedSize()
    }
    .frame(maxWidth: TrackpadTipLayout.width)
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("Over the picture's foot") {
    TrackpadTipNote(tip: PreviewStates.trackpadTip) {}
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
  }
#endif
