import SwiftUI

/// A page of a sheet on iOS that opens pages, as Settings: its parts in one column down the page's ground, scrolling
/// under the system's bar, which holds the page's title in its middle and the way back. The titles over its groups are
/// small, as in iOS's own Settings and the Mac's. Its groups take the sheet's look (``FormLook/sheet``).
struct SheetPage<Content: View>: View {
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: SheetLayout.sectionGap) {
        content
      }
      .padding(SettingsLayout.columnInset)
    }
    .scrollBounceBehavior(.basedOnSize)
    .background {
      // Under the keyboard too: its corners show what stands behind it, which is the sheet's own white otherwise.
      Colors.listGround
        .ignoresSafeArea()
    }
    .sheetPageTitle(title)
  }
}

#if DEBUG
  #Preview("A titled group with its note, light and dark") {
    let keyboard = PreviewStates.mobileSettings.keyboard
    LightAndDark {
      NavigationStack {
        SheetPage(title: PreviewStates.mobileSettings.title) {
          FormGroup(title: keyboard.keys, footnote: keyboard.keysFootnote, look: .sheet) {
            MenuRow(row: keyboard.showKeys) { _ in }
          }
        }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }
#endif
