import SwiftUI

/// One of the panel's last rows, such as Open Echo or Quit, as a menu's item with its shortcut if it has one.
struct PanelMenuRow: View {
  let title: String
  let keys: String
  let shortcut: Character?
  let isLit: Bool
  let hover: (Bool) -> Void
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack {
        Text(title)
          .font(Typography.body)
        Spacer()
        Text(keys)
          .font(Typography.small)
          .tracking(PanelLayout.shortcutTracking)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .padding(.horizontal, PanelLayout.rowPadding)
      .frame(height: PanelLayout.menuRow)
    }
    .buttonStyle(RowButtonStyle(isLit: isLit, radius: Radius.menuRow))
    .keyboardShortcut(shortcut.map { KeyboardShortcut(KeyEquivalent($0)) })
    .onHover(perform: hover)
  }
}

#if DEBUG
  #Preview("Lit") {
    let panel = PreviewStates.panelInUse
    PanelMenuRow(
      title: panel.settings,
      keys: panel.settingsKeys,
      shortcut: panel.settingsKey,
      isLit: true,
      hover: { _ in }
    ) {}
    .samplePanelRow()
  }
#endif
