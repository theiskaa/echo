import SwiftUI

/// A switch as a capsule that fills its room: the accent while on, the quiet wash while off. Its words say which.
struct PillToggleStyle: ToggleStyle {
  func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      configuration.label
        .labelIconToTitleSpacing(ControlLayout.segmentGap)
    }
    .buttonStyle(.capsule(configuration.isOn ? .primary : .quiet, .large, fills: true))
    .accessibilityRepresentation {
      Toggle(isOn: configuration.$isOn) { configuration.label }
    }
  }
}

#if DEBUG
  #Preview("On and off, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.s) {
        ForEach(PreviewStates.settingsMacs.allowed.macs) { mac in
          if let sound = mac.sound {
            Toggle(isOn: .constant(sound.isOn)) {
              Label(sound.shown, systemImage: sound.symbol)
            }
          }
        }
      }
      .toggleStyle(PillToggleStyle())
      .padding()
    }
  }
#endif
