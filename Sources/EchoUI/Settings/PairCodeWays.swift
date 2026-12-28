import SwiftUI

/// "Can't scan?" on the sheet that pairs an iPhone or iPad, and the ways without a camera in its popover. It keeps
/// whether they show, so where it went and came back, as a device scanned the code or the codes stopped, they stay
/// closed until it is clicked again.
struct PairCodeWays: View {
  let title: String
  let ways: String
  @State private var isShown = false

  var body: some View {
    // As tall as the button that takes its place, as the words beside each such button take one line, so Close stays
    // where it is: a second click on that button never closes the sheet.
    Button(title) { isShown = true }
      .buttonStyle(.plain)
      .font(Typography.small)
      .foregroundStyle(Colors.accentInk)
      .frame(height: ControlLayout.largeButton)
      .popover(isPresented: $isShown) {
        Text(ways)
          .font(Typography.small)
          .lineSpacing(Typography.captionLeading)
          .fixedSize(horizontal: false, vertical: true)
          .frame(width: PairCodeLayout.helpWidth)
          .padding(Spacing.l)
      }
  }
}

#if DEBUG
  #Preview("The link, light and dark") {
    LightAndDark {
      PairCodeWays(title: PreviewStates.pairCode.cantScanTitle, ways: PreviewStates.pairCode.cantScan)
        .padding(Spacing.xxl)
        .background(PreviewStates.windowGround)
    }
  }
#endif
