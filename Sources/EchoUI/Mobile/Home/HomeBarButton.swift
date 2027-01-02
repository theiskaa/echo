import SwiftUI

/// One of the home's own round buttons in the bar, where a low room or a long list puts the scan button beside
/// Settings: the system's plain glass, as large as the bar's own buttons at any text size, its symbol in ink. A long
/// press shows it larger.
struct HomeBarButton<Symbol: View>: View {
  /// The side of what it holds, which the system's glass stands round.
  var side = HomeLayout.barButton
  let action: () -> Void
  @ViewBuilder let label: Symbol

  var body: some View {
    Button(action: action) {
      label
        .font(Typography.homeBar)
        // The colour itself, as a button's label draws the primary style in its tint.
        .foregroundStyle(Color.primary)
        .frame(width: side, height: side)
        .contentShape(.circle)
    }
    .buttonStyle(.glass)
    .buttonBorderShape(.circle)
    .accessibilityShowsLargeContentViewer()
    .dynamicTypeSize(HomeLayout.barText)
  }
}

#if DEBUG
  #Preview("Scan beside Settings, light and dark") {
    LightAndDark {
      HStack(spacing: HomeLayout.barGap) {
        if let add = PreviewStates.homeOpen.add {
          HomeBarButton {
          } label: {
            HomeAddLabel(add: add)
          }
        }
        HomeBarButton {
        } label: {
          Label(PreviewStates.mobileHome.home.settings, systemImage: "gearshape")
            .labelStyle(.iconOnly)
        }
      }
      .padding()
    }
  }
#endif
