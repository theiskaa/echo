import SwiftUI

/// Echo's mark beside its name, the title at the leading end of the home's bar: the mark as tall as the name's capitals
/// and standing on its baseline. Both grow with the person's text size, which the bar holds at most at
/// ``HomeLayout/lockupLargest``, so it never cuts them; past that a long press shows them larger. VoiceOver reads the
/// two as Echo's name, the home's heading. The splash's disc may land on the mark's.
struct HomeLockup: View {
  /// "Echo".
  let name: String
  /// Whether the lockup is in sight, so the splash's disc may land on its mark.
  var isInSight = false
  /// The discs the splash may land on, handed over as the environment may not reach the bar; nil where none plays.
  var landings: SplashLandings?
  @ScaledMetric(relativeTo: HomeLayout.lockupGrowth) private var capHeight = HomeLayout.lockupCapHeight

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: HomeLayout.lockupGap) {
      SplashOffer(kind: isInSight ? .label : nil, landings: landings, disc: EchoLayout.disc) { showsDisc in
        EchoMark(active: true, showsDisc: showsDisc)
          // The mark covers only part of the square it draws in: the square is as large as the mark asks, and the
          // lockup is given the mark's own box, so the mark stands on the name's baseline by what shows.
          .frame(width: square, height: square)
      }
      .frame(width: width, height: capHeight)
      .alignmentGuide(.firstTextBaseline) { box in box[.bottom] }
      Text(name)
        .font(Typography.homeLockup)
        .lineLimit(1)
    }
    // A colour, not the hierarchy's style, in which the bar over the iPad's list drew nothing of a canvas.
    .foregroundStyle(Colors.label)
    // The bar lays an item as narrow as it can be, which would cut the name.
    .fixedSize()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(name)
    .accessibilityAddTraits(.isHeader)
    .accessibilityShowsLargeContentViewer {
      Label {
        Text(name)
      } icon: {
        EchoMark(active: true)
      }
    }
  }

  // The mark's width at the name's cap height.
  private var width: CGFloat {
    capHeight * EchoMark.box.width / EchoMark.box.height
  }

  // The square the mark draws in, at that width.
  private var square: CGFloat {
    width * EchoMark.square / EchoMark.box.width
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HomeLockup(name: PreviewStates.homeOpen.title)
        .padding()
    }
  }
#endif
