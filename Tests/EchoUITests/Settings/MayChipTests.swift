import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct MayChipTests {
  @Test("a chip is as wide off as on, so turning one never moves the next from under the pointer")
  func keepsItsWidth() throws {
    for chip in PreviewStates.settingsMacs.macs.flatMap(\.chips) {
      let widths = try [true, false]
        .map { isOn in
          let shown = PreviewStates.variant(chip) { $0.isOn = isOn }
          return try #require(ImageRenderer(content: MayChip(chip: shown) {}).cgImage).width
        }
      #expect(widths[0] == widths[1])
    }
  }

  #if os(macOS)
    @Test("the three chips fit a device's card side by side, with the scroll bar always shown too")
    func fitTheCard() throws {
      let bar = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
      let inset = SettingsLayout.pageInset
      let page = SettingsLayout.window.width - SettingsLayout.sidebarWidth - bar - inset.leading - inset.trailing
      let card = (page - SettingsLayout.cardGap) / CGFloat(SettingsLayout.deviceColumns)
      let chips = try #require(PreviewStates.settingsMacs.macs.first).chips
      let row = HStack(spacing: SettingsLayout.chipGap) {
        ForEach(chips, id: \.title) { MayChip(chip: $0) {} }
      }
      let width = NSHostingView(rootView: row.fixedSize()).fittingSize.width
      #expect(chips.count == 3)
      #expect(width <= card - 2 * SettingsLayout.cardInset)
    }
  #endif
}
