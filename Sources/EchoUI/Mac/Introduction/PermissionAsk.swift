import SwiftUI

/// A permission's row in the introduction, which is a button that asks for it while it is off. It is one view whether
/// or not it is, so its tile turns into the tick and its words fade in their place as it comes on.
struct PermissionAsk: View {
  let permission: MacPermissionState
  let send: (SettingsEvent) -> Void

  var body: some View {
    Button(action: ask) {
      IntroductionRow(
        symbol: permission.symbol,
        tile: permission.tile,
        title: permission.title,
        detail: permission.detail,
        isDimmed: permission.isDimmed
      ) {
        PermissionEnd(standing: permission.standing)
      }
    }
    .buttonStyle(ListRowStyle())
    .disabled(permission.ask == nil)
    // An element of its own, as VoiceOver would call the button of one that is on dimmed: that one is words alone.
    .accessibilityElement()
    .accessibilityLabel(permission.called)
    .accessibilityValue(permission.words, isEnabled: permission.ask != nil)
    .accessibilityInputLabels([permission.title])
    .accessibilityAddTraits(permission.ask == nil ? .isStaticText : .isButton)
    .accessibilityRemoveTraits(permission.ask == nil ? .isButton : .isStaticText)
    .accessibilityAction(.default, ask)
  }

  private func ask() {
    if let ask = permission.ask {
      send(ask.event)
    }
  }
}

#if DEBUG
  #Preview("One to do and one next, light and dark") {
    LightAndDark {
      IntroductionList {
        ForEach(PreviewStates.introductionPermissions[0].state) { permission in
          PermissionAsk(permission: permission) { _ in }
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
