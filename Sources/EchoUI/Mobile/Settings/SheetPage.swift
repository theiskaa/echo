import SwiftUI

/// A page of a sheet on iOS that opens pages, as Settings: its parts in one column down the page's ground, scrolling
/// under the system's bar, which holds the page's title in its middle and the way back. The titles over its groups
/// stand out, as headings.
struct SheetPage<Content: View>: View {
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: MobileLayout.sectionGap) {
        content
      }
      .padding(SettingsLayout.columnInset)
      .headerProminence(.increased)
    }
    .scrollBounceBehavior(.basedOnSize)
    .background(Palette.page)
    .navigationTitle(title)
    #if os(iOS)
      .navigationBarTitleDisplayMode(.inline)
    #endif
  }
}

#if DEBUG
  #Preview("A titled group with its note, light and dark") {
    let general = PreviewStates.mobileSettings.general
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        NavigationStack {
          SheetPage(title: PreviewStates.mobileSettings.title) {
            FormGroup(title: general.thisDevice, footnote: general.footnote, look: .page) {
              FormRow(title: general.name.label) {}
            }
          }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
