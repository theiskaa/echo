#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct SettingsSidebarTests {
    @Test("a search that finds more names than Settings' least height holds keeps the sidebar within the window")
    func manyFoundFit() {
      var state = PreviewStates.settingsSearched.sidebar
      let names = (1...30)
        .map { "Mac \($0)" }
      state.sections = [[SettingsSectionRow(section: .macs, title: "Macs", found: names)]]
      let room = CGSize(width: MainLayout.sidebarWidth, height: SettingsLayout.leastHeight)
      let drawn = NSHostingController(rootView: SettingsSidebar(state: state) { _ in })
        .sizeThatFits(in: room)
      #expect(drawn.height <= room.height)
    }

    @Test("a found name longer than its line goes on to a second, so its end can be read")
    func longFound() {
      let sidebars = ["here", "there"].map { end in
        var state = PreviewStates.settingsSearched.sidebar
        let found = ["Device Control and Data Access \(end)"]
        state.sections = [[SettingsSectionRow(section: .sharing, title: "Sharing", found: found)]]
        return SettingsSidebar(state: state) { _ in }
      }
      let size = CGSize(width: MainLayout.sidebarWidth, height: SettingsLayout.leastHeight)
      let drawn = UnseenWindow.drawings(sidebars, size: size)
      #expect(drawn.count == 2)
      #expect(drawn.first != drawn.last)
    }
  }
#endif
