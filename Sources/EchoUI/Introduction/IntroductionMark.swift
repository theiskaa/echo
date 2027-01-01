import SwiftUI

/// Echo's one mark for the whole introduction, which goes from page to page and is never swapped for another: it
/// fills the square it is given (``IntroductionArrangement``), drawn once at its largest and scaled down, as a canvas
/// drawn anew at every size on its way blurs. It fades where a page has no room for it. While Echo connects it is in
/// the accent colour and sends out rings, as on a visit's note (``EchoRings``). The splash's disc may land on its own.
struct IntroductionMark: View {
  /// The side of the largest square it is given in this room.
  let largest: CGFloat
  var isBusy = false
  @Environment(\.splashLandings) private var landings
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { square in
      // The offer is inside the scale, so the disc's place is measured as it is drawn.
      SplashOffer(kind: .label, landings: landings, disc: EchoLayout.disc) { showsDisc in
        EchoMark(active: false, showsDisc: showsDisc)
          .frame(width: largest, height: largest)
      }
      .scaleEffect(square.size.width / largest)
      .foregroundStyle(isBusy ? Color.accentColor : Colors.label)
      .opacity(isBusy && reduceMotion ? Motion.breatheStill : 1)
      .position(x: square.size.width / 2, y: square.size.height / 2)
      .background {
        if isBusy {
          RingPulses()
            .padding(-square.size.width * IntroductionLayout.ringsPast)
            .transition(.opacity)
        }
      }
      // From nothing it isn't seen until it has grown some way, else it comes as a dot.
      .animation(Motion.introductionPart(comes: square.size.width > 0, after: Motion.introductionTurn)) { drawn in
        drawn.opacity(square.size.width == 0 ? 0 : 1)
      }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("On a page, over the welcome and connecting, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.xl) {
        ForEach([PreviewStates.introductionRooms[3].measures.small, .init(middle: 0, scale: 1)], id: \.scale) { place in
          IntroductionMark(largest: EchoMark.square)
            .frame(width: place.side, height: place.side)
        }
        IntroductionMark(largest: EchoMark.square, isBusy: true)
          .frame(width: PreviewStates.introductionRooms[3].measures.small.side)
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
