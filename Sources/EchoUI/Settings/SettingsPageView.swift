import SwiftUI

/// A section's page in its column: the line saying what it is for, quietly, in line with its rows' words, and its
/// groups the same apart on every page, in the Mac's Settings' look (``FormLook/card``) with its push buttons. The
/// title band names the section; the page doesn't again.
struct SettingsPageView: View {
  let page: SettingsPage
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.leadGap) {
      if let lead = page.lead {
        Text(lead)
          .font(Typography.settingsLead)
          .lineSpacing(Typography.settingsLeading)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.horizontal, SettingsLayout.wordsInset)
      }
      VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
        content
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .environment(\.formLook, .card)
  }

  @ViewBuilder private var content: some View {
    switch page.content {
    case .sharing(let sharing):
      SharingPage(state: sharing, send: send)
    case .macs(let macs):
      MacsPage(state: macs, send: send)
    case .picture(let picture):
      PicturePage(state: picture) { send(.picture($0)) }
    case .keyboard(let keyboard):
      KeyboardPage(state: keyboard, send: send)
    case .about(let about):
      AboutPage(state: about, send: send)
    }
  }
}

#if DEBUG
  #Preview("Every section's page") {
    ScrollView {
      VStack(spacing: Spacing.xxxl) {
        ForEach(PreviewStates.settingsHome.pages, id: \.section) { page in
          SettingsPageView(page: page) { _ in }
        }
      }
      .padding(SettingsLayout.columnInset)
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    .background(Palette.settingsPane)
  }
#endif
