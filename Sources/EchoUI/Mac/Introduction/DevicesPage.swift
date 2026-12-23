import SwiftUI

/// The middle of the introduction's last page on the Mac: a code for an iPhone or iPad beside the person's other Macs,
/// which have the whole of it on a Mac that nothing can open.
struct DevicesPage: View {
  let devices: MacDevicesState
  let middle: IntroductionMiddle
  let send: (MainEvent) -> Void

  var body: some View {
    middle.halves {
      if let phone = devices.phone {
        PhoneCard(
          phone: phone,
          joined: devices.joined,
          paired: devices.paired,
          width: middle.half,
          showsPicture: middle.showsPicture
        ) {
          send(.introduction(.settings($0)))
        }
      }
      MacsCard(devices: devices, width: devices.phone == nil ? middle.width : middle.half, send: send)
        .frame(minHeight: middle.halfHeight, maxHeight: .infinity)
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("Shared, and only seeing, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        DevicesPage(devices: PreviewStates.introductionDevices, middle: PreviewStates.introductionBox) { _ in }
        DevicesPage(devices: PreviewStates.introductionOnlyMacs, middle: PreviewStates.introductionBox) { _ in }
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
