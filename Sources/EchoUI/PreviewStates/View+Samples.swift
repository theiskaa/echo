#if DEBUG
  import SwiftUI

  extension View {
    func sampleColumn(on ground: Color = Colors.card) -> some View {
      padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(ground)
    }

    func sampleSettings() -> some View {
      padding(SettingsLayout.pageInset)
        .frame(width: SettingsLayout.window.width - SettingsLayout.sidebarWidth)
        .background(Colors.settingsPage)
    }

    func sampleSettingsSidebar() -> some View {
      padding(SettingsLayout.sidebarInset)
        .frame(width: SettingsLayout.sidebarWidth)
        .background(Colors.settingsSidebar)
    }

    func sampleSidebar() -> some View {
      padding(MainLayout.sidebarInset)
        .frame(width: MainLayout.sidebarWidth)
        .background(Colors.groundRecessed)
    }

    func sampleOver(_ ground: some ShapeStyle) -> some View {
      padding(Spacing.l)
        .background(ground)
    }

    func samplePanelRow() -> some View {
      frame(width: PanelLayout.width)
        .padding()
    }
  }
#endif
