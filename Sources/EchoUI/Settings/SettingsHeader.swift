import SwiftUI

/// The title band over a page of the Mac's Settings, on the window buttons' line: Back and Forward in one capsule, then
/// the page's name. The window can be dragged by it.
struct SettingsHeader: View {
  let state: SettingsHeaderState
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: SettingsLayout.headerGap) {
      HStack(spacing: .zero) {
        step("chevron.left", state.back, enabled: state.canGoBack, event: .back)
        Colors.groupStroke
          .frame(width: ControlLayout.hairline * 2, height: SettingsLayout.stepLine)
        step("chevron.right", state.forward, enabled: state.canGoForward, event: .forward)
      }
      .background(Colors.settingsSteps, in: outline)
      .overlay {
        outline
          .strokeBorder(Colors.groupStroke, lineWidth: ControlLayout.hairline)
          .allowsHitTesting(false)
      }
      Text(state.title)
        .font(Typography.settingsTitle)
        .lineLimit(1)
        .accessibilityAddTraits(.isHeader)
      Spacer(minLength: .zero)
    }
    .padding(.leading, SettingsLayout.headerInset)
    .padding(.trailing, SettingsLayout.pageInset.trailing)
    .frame(height: WindowChrome.titleBand)
    .background {
      Color.clear
        .contentShape(Rectangle())
        #if os(macOS)
          .gesture(WindowDragGesture())
        #endif
    }
  }

  // Round ends by circles: a capsule's own hairline draws a stray line beside each end.
  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: SettingsLayout.stepHeight / 2, style: .circular)
  }

  private func step(_ symbol: String, _ name: String, enabled: Bool, event: SettingsEvent) -> some View {
    Button {
      send(event)
    } label: {
      Image(systemName: symbol)
        .font(Typography.settingsStep)
        .foregroundStyle(enabled ? HierarchicalShapeStyle.primary : .tertiary)
        .frame(width: SettingsLayout.stepWidth, height: SettingsLayout.stepHeight)
    }
    .buttonStyle(PillRowStyle(outline: outline))
    .disabled(!enabled)
    // One with nowhere to go doesn't light under the pointer either.
    .allowsHitTesting(enabled)
    .help(name)
    .accessibilityLabel(name)
  }
}

#if DEBUG
  #Preview("Nowhere to go, and back, light and dark") {
    LightAndDark {
      VStack(spacing: .zero) {
        SettingsHeader(state: PreviewStates.settings(.thisMac).header) { _ in }
        SettingsHeader(state: PreviewStates.settings(.macs).header) { _ in }
      }
      .frame(width: SettingsLayout.window.width - SettingsLayout.sidebarWidth)
      .background(Colors.settingsPage)
    }
  }
#endif
