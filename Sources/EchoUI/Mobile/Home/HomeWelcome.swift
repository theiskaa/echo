import SwiftUI

/// The page beside the list while this device knows no Mac: the home's words, the Macs found nearby, and the steps with
/// its buttons under them, one column in the middle of the page; in a low, wide page the words and the buttons beside
/// the steps, as the home has them on a phone held sideways. The list beside it says what it will hold. Pulling it down
/// looks for the Macs again, as on the home.
struct HomeWelcome: View {
  /// The home whose words it says.
  let home: HomeState
  let send: (MobileEvent) -> Void
  /// Looks for the Macs again as the page is pulled down, whose spinner stays until it returns.
  var look: @MainActor () async -> Void = {}
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    GeometryReader { room in
      PageScroll {
        words(beside: besides(in: room.size))
          .padding(.vertical, Spacing.xl)
      }
      .refreshable { await look() }
    }
    // Macs found nearby come in and go in place, what is under them making them room.
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.nearby.map(\.id))
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: home.empty?.localNetwork)
  }

  @ViewBuilder private func words(beside: Bool) -> some View {
    if let empty = home.empty, let add = home.add {
      let actions = HomeFirstActions(add: add, other: empty.other, send: send)
      HomeEmpty(
        empty: empty,
        beside: beside ? actions : nil,
        page: beside ? nil : actions,
        looking: home.looking,
        holdsLooking: home.nearby.isEmpty,
        send: send
      ) {
        if !home.nearby.isEmpty {
          HomeSection(heading: home.nearbyHeading) {
            HomeMacRows(macs: home.nearby, oneCard: true, send: send) { _ in
            }
          }
        }
      }
      .frame(maxWidth: beside ? HomeLayout.emptyWideColumn : MainLayout.pageWidth)
    }
  }

  // Whether its words stand beside its steps; never where text is at an accessibility size, which has no room there.
  private func besides(in room: CGSize) -> Bool {
    !textSize.isAccessibilitySize && HomeLayout.emptySideBySide(in: room)
  }
}

#if DEBUG
  #Preview("Beside the list, light and dark") {
    LightAndDark {
      HomeWelcome(home: PreviewStates.mobileHomeNone(looking: true).home) { _ in }
        .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.iPadSize.height)
        .background(Colors.listGround)
    }
  }

  #Preview("With a Mac found nearby, and in a low, wide page") {
    VStack(spacing: 0) {
      HomeWelcome(home: PreviewStates.mobileHomeFound(paired: false).home) { _ in }
        .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.iPadSize.height)
      HomeWelcome(home: PreviewStates.mobileHomeFound(paired: false).home) { _ in }
        .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
    }
    .background(Colors.listGround)
  }
#endif
