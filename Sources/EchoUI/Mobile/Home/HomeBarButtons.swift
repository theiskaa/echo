import SwiftUI

/// The home's own round buttons at the trailing end of its bar: the scan button, where the bar has it, beside Settings.
struct HomeBarButtons: View {
  /// What the scan button does; nil where the bar has none.
  let add: HomeAction?
  /// "Settings", the gear's name.
  let settings: String
  /// The side of what each holds.
  var side = HomeLayout.barButton
  let send: (MobileEvent) -> Void

  var body: some View {
    HStack(spacing: HomeLayout.barGap) {
      if let add {
        HomeBarButton(side: side) {
          send(add.event)
        } label: {
          HomeAddLabel(add: add)
        }
      }
      HomeBarButton(side: side) {
        send(.openSettings)
      } label: {
        Label(settings, systemImage: Self.settingsSymbol)
          .labelStyle(.iconOnly)
      }
    }
  }

  /// The gear.
  static var settingsSymbol: String {
    "gearshape"
  }
}

#if DEBUG
  #Preview("Scan beside Settings, light and dark") {
    LightAndDark {
      HomeBarButtons(add: PreviewStates.homeOpen.add, settings: PreviewStates.homeOpen.settings) { _ in }
        .padding()
    }
  }
#endif
