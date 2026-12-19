import SwiftUI

/// The keys row in Customize Keys, as it lays out at the window's width, made smaller where the page is narrower than
/// the window, its touches off. It tells how it laid out, which the line under it says.
struct KeyRowEditorPreview: View {
  let state: KeyRowState
  /// The window's width the row lays out at; nil for the page's own.
  let width: CGFloat?
  let laidOut: (KeyRowMode) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @State private var room: CGFloat = 0

  var body: some View {
    KeyRow(state: state) { event in
      if case .laidOut(let mode, _) = event {
        laidOut(mode)
      }
    }
    .frame(width: fit.width)
    .scaleEffect(fit.scale)
    .frame(width: room, height: KeyRowFit.height(key: scaled) * fit.scale)
    .frame(maxWidth: .infinity)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { width in
      room = width
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  // The row at the window's width, made smaller where the page is narrower.
  private var fit: (width: CGFloat, scale: CGFloat) {
    KeyRowFit.preview(width: width, room: room)
  }
}

#if DEBUG
  #Preview("At the page's own width, and a wide window's row made smaller") {
    VStack(spacing: Spacing.l) {
      ForEach([nil, PreviewStates.iPadSize.width], id: \.self) { width in
        KeyRowEditorPreview(state: PreviewStates.keyRowEditor.preview, width: width) { _ in }
      }
    }
    .frame(width: PreviewStates.phoneWidth)
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
