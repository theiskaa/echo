import SwiftUI

/// Echo's one mark for the whole introduction, which goes from page to page and is never swapped for another: it
/// fills the square it is given (``IntroductionArrangement``), drawn once at its largest and scaled down, as a canvas
/// drawn anew at every size on its way blurs. While Echo looks for a Mac, or a Mac is asked, three rings go out from
/// it, one after the other. With Reduce Motion on, the rings stand. The splash's disc may land on its own.
struct IntroductionMark: View {
  let mark: IntroductionFrameState.Mark
  /// The side of the largest square it is given in this room.
  let largest: CGFloat
  /// How far a ring is from the mark's middle, at the ring's own size.
  let ring: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.splashLandings) private var landings

  var body: some View {
    GeometryReader { square in
      ZStack {
        if hasRings, square.size.width > 0 {
          Rings(radius: ring)
            .transition(.opacity)
        }
        // The offer is inside the scale, so the disc's place is measured as it is drawn.
        SplashOffer(kind: mark == .hidden ? nil : .label, landings: landings, disc: EchoLayout.disc) { showsDisc in
          EchoMark(active: false, showsDisc: showsDisc)
            .frame(width: largest, height: largest)
        }
        .scaleEffect(square.size.width / largest)
      }
      .foregroundStyle(Colors.label)
      .position(x: square.size.width / 2, y: square.size.height / 2)
    }
    .opacity(mark == .hidden ? 0 : 1)
    .animation(reduceMotion ? Motion.reduced : Motion.introductionFade, value: mark)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private var hasRings: Bool {
    switch mark {
    case .looking, .waiting: true
    case .welcome, .small, .still, .hidden: false
    }
  }

  // The rings, from the moment they show, whose size is their own and not the mark's.
  private struct Rings: View {
    let radius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
      if reduceMotion {
        ZStack {
          ForEach(IntroductionLayout.ringsStill, id: \.self) { scale in
            ring(RingPulse(scale: scale, opacity: IntroductionLayout.ringStillOpacity))
          }
        }
      } else {
        TimelineView(.animation) { context in
          ZStack {
            ForEach(0..<MainLayout.ringCount, id: \.self) { ring in
              self.ring(RingPulse.at(context.date.timeIntervalSince(start), ring: ring, of: .introduction))
            }
          }
        }
      }
    }

    private func ring(_ pulse: RingPulse) -> some View {
      Circle()
        .stroke(lineWidth: IntroductionLayout.ringLine)
        .frame(width: radius * 2, height: radius * 2)
        .scaleEffect(pulse.scale)
        .opacity(pulse.opacity)
    }
  }
}

#if DEBUG
  #Preview("On a page, over the welcome and waiting, light and dark") {
    LightAndDark {
      HStack(spacing: 0) {
        ForEach([IntroductionFrameState.Mark.small, .welcome, .waiting], id: \.self) { mark in
          IntroductionMark(mark: mark, largest: EchoMark.square, ring: PreviewStates.introductionRooms[3].measures.ring)
            .frame(width: EchoMark.square, height: EchoMark.square)
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth)
        }
      }
      .background(Colors.page)
    }
  }
#endif
