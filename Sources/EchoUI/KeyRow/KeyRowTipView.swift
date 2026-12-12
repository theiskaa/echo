import SwiftUI

/// A tip over the keys row's trailing end (``KeyRowTip``), on the control note's dark chip with its corners rounded, as
/// its words run to two lines or more: the words, then its button, as Open Settings, in the accent.
struct KeyRowTipView: View {
  let tip: KeyRowTip
  let open: () -> Void

  var body: some View {
    OverlayChip(height: ControlLayout.noteChip, corner: KeyRowLayout.tipCorner) {
      Text(tip.words)
        .font(Typography.small)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, KeyRowLayout.tipPadding)
      if let title = tip.open {
        Button(title, action: open)
          .font(Typography.small.weight(.semibold))
          .foregroundStyle(Color.accentColor)
          .buttonStyle(.plain)
          .fixedSize()
      }
    }
    .frame(maxWidth: KeyRowLayout.tipWidth)
    // As tall as its words, wherever it stands: over the row it stands on nothing as tall.
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("The paste tip, over a picture") {
    if let tip = PreviewStates.keyRowPasteTip.tip {
      KeyRowTipView(tip: tip) {}
        .padding(Spacing.l)
        .background(PreviewStates.wallpaper)
    }
  }
#endif
