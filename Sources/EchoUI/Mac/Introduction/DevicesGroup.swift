import SwiftUI

/// A group of devices on the introduction's last page: a small heading, with whatever stands beside it, over a list.
struct DevicesGroup<Beside: View, Rows: View>: View {
  let heading: String
  @ViewBuilder let beside: Beside
  @ViewBuilder let rows: Rows

  var body: some View {
    VStack(spacing: IntroductionLayout.headingGap) {
      HStack(spacing: Spacing.s) {
        Text(heading)
          .font(Typography.headline)
          .foregroundStyle(Colors.secondaryLabel)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 0)
        beside
      }
      .frame(height: IntroductionLayout.heading)
      .padding(.horizontal, IntroductionLayout.rowSide)
      IntroductionList {
        rows
      }
    }
    // What stands beside the heading moves with it, one that comes while the group makes way for a problem too.
    .geometryGroup()
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      DevicesGroup(heading: PreviewStates.introductionDevices.heading) {
        DevicesLook(look: PreviewStates.lookAgain) {}
      } rows: {
        ForEach(PreviewStates.introductionFound.rows) { row in
          IntroductionRow(symbol: row.symbol, title: row.title, detail: row.detail, dot: Colors.live, look: .compact)
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
