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
      .padding(.bottom, IntroductionLayout.scrollFade)
      .id(Self.place)
      .padding(.bottom, -IntroductionLayout.scrollFade)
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
            title: elsewhere.title,
            detail: elsewhere.detail,
            look: .compact
          ) {
            if let tailscale = devices.tailscale {
              RowButton(title: tailscale.title) { send(tailscale.event) }
            }
          }
          // Offered less than its words need, as where they wrap, a row would close up on them.
          .fixedSize(horizontal: false, vertical: true)
        }
      }
      Text(devices.getEcho)
        .font(Typography.introductionNote)
        .foregroundStyle(.secondary)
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
