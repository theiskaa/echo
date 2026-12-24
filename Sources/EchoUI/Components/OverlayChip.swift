import SwiftUI

/// A solid dark capsule over the picture: the control note, Reconnecting, the watching-only note; with its corners
/// rounded instead where its words run to more than one line.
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
    .foregroundStyle(Colors.overlayText)
    .padding(.horizontal, ControlLayout.chipPadding)
    .padding(.vertical, corner == nil ? .zero : ControlLayout.wrappedNotePadding)
    .controlHeight(height)
    .background(Colors.overlay, in: shape)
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
