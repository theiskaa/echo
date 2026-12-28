import SwiftUI

/// What else helps to add a device, last on the introduction's last page: quiet words that open in their place to how a
/// Mac on another network is found and where to get Echo. The page scrolls to what opened where it has to.
struct OtherWays: View {
  let devices: MacDevicesState
  let send: (SettingsEvent) -> Void
  @State private var isOpen = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  private static let place = "ways"

  var body: some View {
    ScrollViewReader { page in
      ZStack(alignment: .top) {
        if isOpen {
          opened
            .transition(Motion.introductionRise(still: reduceMotion))
        } else {
          Button(devices.otherWays) { isOpen = true }
            .buttonStyle(IntroductionLinkStyle())
            .font(Typography.body)
            .transition(Motion.introductionSwap)
        }
      }
      .id(Self.place)
      .animation(Motion.introductionMove(still: reduceMotion), value: isOpen)
      .onChange(of: isOpen) {
        withAnimation(Motion.introductionMove(still: reduceMotion)) {
          page.scrollTo(Self.place, anchor: .bottom)
        }
      }
    }
  }

  private var opened: some View {
    VStack(spacing: IntroductionLayout.waysGap) {
      if let elsewhere = devices.elsewhere {
        IntroductionList {
          IntroductionRow(
            symbol: "network",
            title: elsewhere.line.title,
            detail: elsewhere.line.detail,
            look: .compact
          ) {
            RowButton(title: elsewhere.action.title) { send(elsewhere.action.event) }
          }
        }
      }
      Text(devices.getEcho)
        .font(Typography.introductionNote)
        .foregroundStyle(Colors.secondaryLabel)
        .multilineTextAlignment(.center)
    }
  }
}

#if DEBUG
  #Preview("Click to open, light and dark") {
    LightAndDark(alignment: .top) {
      OtherWays(devices: PreviewStates.introductionDevices) { _ in }
        .frame(width: PreviewStates.introductionBox.width)
        .padding()
        .background(Colors.page)
    }
  }
#endif
