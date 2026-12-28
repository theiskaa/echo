import SwiftUI

/// A card of rows in the middle of an introduction page, with a thin line between two, as a group in Settings: filled,
/// with no edge. A row that comes rises into its place as it fades in while the rows under it make room, and one that
/// goes only fades as the rest close up; what stands under the card moves with it where the page animates it
/// (``Motion/introductionMove(still:after:)``). A row that takes another's place under the same identity stays, and its
/// words fade to the new ones.
struct IntroductionList<Rows: View>: View {
  @ViewBuilder let rows: Rows
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Group(subviews: rows) { rows in
      VStack(spacing: 0) {
        ForEach(rows) { row in
          VStack(spacing: 0) {
            if row.id != rows.first?.id {
              Divider()
                .padding(.horizontal, IntroductionLayout.rowSide)
            }
            row
          }
          // Words and a tile that change while the row moves go with it, rather than each at its own pace.
          .geometryGroup()
          .modifier(IntroductionPlace())
          .transition(Motion.introductionRise(still: reduceMotion))
        }
      }
      .coordinateSpace(.named(IntroductionPlace.space))
      .frame(maxWidth: .infinity)
      .background(Colors.introductionCard)
      .clipShape(RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner, style: .continuous))
      .animation(Motion.introductionMove(still: reduceMotion), value: rows.map(\.id))
    }
  }
}

#if DEBUG
  #Preview("Click for one more, light and dark") {
    @Previewable @State var count = 1
    LightAndDark {
      IntroductionList {
        ForEach(PreviewStates.introductionNearby.prefix(count)) { mac in
          IntroductionRow(symbol: mac.symbol, title: mac.name, detail: mac.detail, dot: Colors.live, look: .compact)
        }
      }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth, alignment: .top)
      .padding()
      .background(Colors.page)
    }
    .onTapGesture { count = count % 2 + 1 }
  }
#endif
