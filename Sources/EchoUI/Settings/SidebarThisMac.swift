import SwiftUI

/// This Mac at the top of Settings' sidebar: its icon, bright while it is shared and dim while it isn't, its name, a
/// word on which, after a dot where something is wrong, and the switch that shares it. Pressed anywhere but on the
/// switch, it opens this Mac's page.
struct SidebarThisMac: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void
  // The switch's own room, which the name is cut short before.
  @State private var switchWidth: CGFloat = 0

  var body: some View {
    Button {
      send(.choose(.thisMac))
    } label: {
      HStack(spacing: SettingsLayout.thisMacGap) {
        DeviceSymbol(name: state.symbol)
          .font(Typography.sidebarMac)
          .foregroundStyle(state.share.isOn ? HierarchicalShapeStyle.primary : .tertiary)
          .frame(width: SettingsLayout.thisMacIcon)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: SettingsLayout.thisMacLineGap) {
          Text(state.name)
            .font(Typography.settingsThisMac)
            .lineLimit(SettingsLayout.deviceNameLines)
            .minimumScaleFactor(SettingsLayout.thisMacLeastScale)
          HStack(spacing: ControlLayout.dotGap) {
            if state.hasProblem {
              StateDot(color: Colors.waiting)
            }
            if let standing = state.share.detail {
              Text(standing)
                .font(Typography.settingsStanding)
                .foregroundStyle(Colors.secondaryLabel)
                .lineLimit(1)
            }
          }
        }
        Spacer(minLength: .zero)
      }
      .padding(.leading, SettingsLayout.thisMacInset)
      .padding(.trailing, SettingsLayout.thisMacInset + switchWidth + SettingsLayout.thisMacGap)
      .padding(.vertical, SettingsLayout.thisMacRoom)
      .frame(minHeight: SettingsLayout.thisMacHeight)
    }
    .buttonStyle(PillRowStyle(isSelected: isChosen, chosen: Colors.settingsChosen, outline: outline))
    .background(Colors.settingsThisMac, in: outline)
    .chosenEdge(isChosen, outline: outline)
    .help(state.name)
    // Else the help, which its words say already, is said again as the hint.
    .accessibilityHint("")
    .accessibilityAddTraits(isChosen ? .isSelected : [])
    .overlay(alignment: .trailing) {
      Toggle(state.share.title, isOn: Binding(get: { state.share.isOn }, set: { send(.share($0)) }))
        .toggleStyle(.switch)
        .controlSize(.small)
        .labelsHidden()
        .disabled(!state.share.isEnabled)
        .onGeometryChange(for: CGFloat.self) {
          $0.size.width
        } action: {
          switchWidth = $0
        }
        .padding(.trailing, SettingsLayout.thisMacInset)
    }
    .animation(Motion.strong(Motion.crossFade), value: state.share.isOn)
  }

  private var isChosen: Bool {
    state.selected == .thisMac
  }

  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: SettingsLayout.thisMacRadius, style: .continuous)
  }
}

#if DEBUG
  #Preview("Shared, not shared, sharing that couldn't start, and its page shown, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        SidebarThisMac(state: PreviewStates.settings(.macs).sidebar) { _ in }
        SidebarThisMac(state: PreviewStates.settings(.macs, thisMac: PreviewStates.settingsNotShared).sidebar) { _ in }
        SidebarThisMac(state: PreviewStates.settingsWaiting.sidebar) { _ in }
        SidebarThisMac(state: PreviewStates.settings(.thisMac).sidebar) { _ in }
      }
      .sampleSettingsSidebar()
    }
  }
#endif
