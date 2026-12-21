#if DEBUG
  import SwiftUI

  extension View {
    func sampleColumn(on ground: Color = Colors.settingsPane) -> some View {
      padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(ground)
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
