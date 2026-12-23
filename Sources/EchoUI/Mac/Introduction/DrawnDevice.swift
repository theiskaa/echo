import SwiftUI

/// A device drawn with plain shapes at any width (``DrawnDeviceLook``), with something on its screen.
struct DrawnDevice<Screen: View>: View {
  let look: DrawnDeviceLook
  let width: CGFloat
  @ViewBuilder let screen: Screen

  var body: some View {
    VStack(spacing: 0) {
      screen
        .frame(width: width * (look.face - look.edge * 2), height: width * (look.height - look.edge * 2))
        .clipShape(rounded(look.corner - look.edge))
        .padding(width * look.edge)
        .background(Colors.drawnEdge, in: rounded(look.corner))
        .overlay {
          rounded(look.corner)
            .strokeBorder(Colors.drawnRim, lineWidth: ControlLayout.hairline)
        }
      if look.base > 0 {
        UnevenRoundedRectangle(bottomLeadingRadius: width * look.base, bottomTrailingRadius: width * look.base)
          .fill(Colors.drawnBase)
          .frame(width: width, height: width * look.base)
      }
    }
    .frame(width: width)
    .accessibilityHidden(true)
  }

  private func rounded(_ share: CGFloat) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: width * share, style: .continuous)
  }
}

#if DEBUG
  #Preview("A Mac, an iPad and an iPhone, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        DrawnDevice(look: .mac, width: IntroductionLayout.sharedMac.width) { DrawnDesktop.here }
        DrawnDevice(look: .iPad, width: IntroductionLayout.codePad) { DrawnDesktop.there }
        DrawnDevice(look: .iPhone, width: IntroductionLayout.codePhone) { Colors.page }
      }
      .padding()
      .background(Colors.plate)
    }
  }
#endif
