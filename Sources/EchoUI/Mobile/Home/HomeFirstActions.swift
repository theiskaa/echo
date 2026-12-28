import SwiftUI

/// What the home with no Mac offers to do: the one thing to do, "Scan Code" or "Add a Device", blue and as wide as its
/// room, quiet while a Mac found nearby is the one thing to do, and under it in ink the way to the page for adding a
/// Mac, where there is one. Upright they stand at the window's foot, where the thumb is; in a low, wide room under the
/// home's words; and on the page beside the list under the steps, or over them where that page is low. They grow with
/// the person's text size as far as the bar's lockup does, so they leave the steps their room, and a long press shows
/// each larger.
struct HomeFirstActions: View {
  let add: HomeAction
  /// The way to the page for adding a Mac; nil where ``add`` opens it, or a found Mac's page shows beside.
  let other: HomeAction?
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: Spacing.xs) {
      Button {
        send(add.event)
      } label: {
        if let symbol = add.symbol {
          Label(add.title, systemImage: symbol)
        } else {
          Text(add.title)
        }
      }
      .buttonStyle(.capsule(add.isPrimary ? .primary : .secondary, .page, fills: true))
      .accessibilityShowsLargeContentViewer()
      if let other {
        Button {
          send(other.event)
        } label: {
          Text(other.title)
            .font(Typography.name)
            .frame(maxWidth: .infinity, minHeight: ControlLayout.pageButton)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityShowsLargeContentViewer()
      }
    }
    .dynamicTypeSize(...HomeLayout.lockupLargest)
    // It goes quiet as the row of the Mac found glides in, on the same move, which never reaches it at the window's
    // foot.
    .animation(reduceMotion ? Motion.reduced : Motion.slide, value: add.isPrimary)
  }
}

#if DEBUG
  #Preview("With the other ways and without, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeFirstActions(add: PreviewStates.homeScanCode, other: PreviewStates.homeEmpty.other) { _ in }
        HomeFirstActions(add: PreviewStates.homeScanCode, other: nil) { _ in }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
