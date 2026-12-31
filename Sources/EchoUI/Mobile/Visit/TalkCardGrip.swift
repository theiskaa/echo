import SwiftUI

/// The grip that makes the card of what the person says larger or smaller in full screen: an arc round the card's
/// corner, as a window's on an iPad.
struct TalkCardGrip: View {
  /// The corner it stands at.
  let corner: TalkCardLayout.Grip
  /// What it changes, for assistive technologies.
  let name: String
  /// The card is made one step larger, or smaller.
  let step: (_ larger: Bool) -> Void

  var body: some View {
    ZStack {
      arc(TalkCardLayout.gripGround, Colors.page)
      arc(TalkCardLayout.gripInk, Colors.secondaryLabel)
    }
    // Drawn for the right of the foot.
    .scaleEffect(x: corner.right ? 1 : -1, y: corner.low ? 1 : -1)
    .frame(width: TalkCardLayout.gripReach, height: TalkCardLayout.gripReach)
    .contentShape(.rect)
    .accessibilityElement()
    .accessibilityLabel(name)
    .accessibilityAdjustableAction { way in
      step(way == .increment)
    }
  }

  // A quarter of a circle round the card's own corner, whose middle is as far from this one's as the card's corner is.
  private func arc(_ width: CGFloat, _ color: Color) -> some View {
    let round = (TalkLayout.cardCorner + TalkCardLayout.gripGap) * 2
    let back = -TalkLayout.cardCorner - TalkCardLayout.gripOut
    return Circle()
      .trim(from: TalkCardLayout.gripArc.lowerBound, to: TalkCardLayout.gripArc.upperBound)
      .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
      .frame(width: round, height: round)
      .offset(x: back, y: back)
      .frame(width: .zero, height: .zero)
  }
}

#if DEBUG
  #Preview("At each corner") {
    HStack(spacing: Spacing.xl) {
      ForEach([true, false], id: \.self) { right in
        ForEach([true, false], id: \.self) { low in
          TalkCardGrip(corner: TalkCardLayout.Grip(right: right, low: low), name: "Card Size") { _ in }
        }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
