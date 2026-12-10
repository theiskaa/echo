import SwiftUI

/// A solid dark capsule over the picture: the control note, Reconnecting, the watching-only note; with its corners
/// rounded instead where its words run to more than one line, as the keys row's paste tip.
struct OverlayChip<Content: View>: View {
  /// Its height, or the least it takes where a control grows with its words.
  var height = ControlLayout.chip
  /// Its corners' radius; nil for a capsule.
  var corner: CGFloat?
  @ViewBuilder let content: Content

  var body: some View {
    HStack(spacing: Spacing.s) {
      content
    }
    .font(Typography.callout)
    .foregroundStyle(Palette.overlayText)
    .padding(.horizontal, ControlLayout.chipPadding)
    .controlHeight(height)
    .background(Palette.overlay, in: shape)
  }

  private var shape: AnyShape {
    if let corner {
      AnyShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    } else {
      AnyShape(Capsule())
    }
  }
}

#if DEBUG
  #Preview("Over a picture") {
    OverlayChip {
      Text(PreviewStates.controlling.controlNote.lead)
    }
    .padding()
    .background(.teal)
  }
#endif
