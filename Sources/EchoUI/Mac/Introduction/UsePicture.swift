import SwiftUI

/// What a choice on the introduction's Use page means, drawn: this Mac's screen on an iPad and an iPhone beside it, or
/// another Mac's screen in Echo on this one. It stands on its floor and is drawn smaller in a narrower half.
struct UsePicture: View {
  /// Whether it is the choice to share this Mac.
  let shares: Bool
  /// How wide the half it stands in is.
  let half: CGFloat

  var body: some View {
    ZStack(alignment: .bottomLeading) {
      if shares {
        device(IntroductionLayout.sharedMac) { width in
          DrawnDevice(look: .mac, width: width) { DrawnDesktop.here }
        }
        device(IntroductionLayout.sharedPad) { DrawnVisitor.iPad(width: $0) }
        device(IntroductionLayout.sharedPhone) { DrawnVisitor.iPhone(width: $0) }
      } else {
        device(IntroductionLayout.seeingMac) { width in
          DrawnDevice(look: .mac, width: width) { DrawnDesktop.seeing }
        }
      }
    }
    .frame(width: half, alignment: .bottomLeading)
    .frame(minHeight: IntroductionLayout.choicePicture * scale, maxHeight: .infinity, alignment: .bottomLeading)
    .background(Colors.plate)
    .accessibilityHidden(true)
  }

  private var scale: CGFloat {
    half / IntroductionLayout.drawnHalf
  }

  private func device(_ place: DrawnPlace, @ViewBuilder _ draw: (CGFloat) -> some View) -> some View {
    let place = place.scaled(by: scale)
    return draw(place.width)
      .padding(.leading, place.leading)
      .padding(.bottom, place.floor)
  }
}

#if DEBUG
  #Preview("Both, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([true, false], id: \.self) { shares in
          UsePicture(shares: shares, half: IntroductionLayout.drawnHalf)
        }
      }
      .fixedSize()
      .padding()
      .background(Colors.card)
    }
  }
#endif
