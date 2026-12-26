import SwiftUI

/// Echo's mark as it stands on the status colour while Macs are connected, its ring filled in: on the menu bar's
/// capsule, and on a colour's tile on General.
struct StatusMark: View {
  /// The mark's height; its width follows.
  let height: CGFloat
  /// The mark's colour.
  let ink: Color

  var body: some View {
    EchoMark(active: true)
      .foregroundStyle(ink)
      .frame(width: square, height: square)
      .frame(width: height * EchoMark.box.width / EchoMark.box.height, height: height)
      .clipped()
      .accessibilityHidden(true)
  }

  // The square the mark is drawn in, of which it covers the middle.
  private var square: CGFloat {
    height * EchoMark.square / EchoMark.box.height
  }
}

#if DEBUG
  #Preview("On the menu bar's capsule, in each colour") {
    HStack(spacing: Spacing.s) {
      ForEach(PreviewStates.statusColor.choices, id: \.color) { choice in
        StatusMark(height: PanelLayout.glyphCapsuleMark, ink: choice.color.ink)
          .padding(.horizontal, PanelLayout.glyphCapsulePadding)
          .frame(height: PanelLayout.glyphCapsule)
          .background(choice.color.fill, in: Capsule())
      }
    }
    .padding()
  }
#endif
