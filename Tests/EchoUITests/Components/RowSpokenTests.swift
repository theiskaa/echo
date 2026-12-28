#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct RowSpokenTests {
    private let size = CGSize(width: 400, height: 200)

    @Test("VoiceOver comes to a settings row once: its switch says the row's title and the line under it")
    func switchSaysItsRow() throws {
      let row = PreviewStates.settingsGeneral.openAtLogin
      let detail = try #require(row.detail)
      let spoken = UnseenWindow.spoken(in: SwitchRow(row: row) { _ in }, size: size)
      #expect(spoken.count == 1)
      #expect(spoken.first?.hasPrefix("\(row.title), \(detail)") == true)
    }

    @Test("a slider's row says its title once")
    func sliderSaysItsRow() {
      let row = PreviewStates.mobileSettings.touch.trackingSpeed
      let spoken = UnseenWindow.spoken(in: SliderRow(row: row) { _ in }, size: size)
      #expect(spoken.filter { $0.contains(row.title) }.count == 1)
    }
  }
#endif
