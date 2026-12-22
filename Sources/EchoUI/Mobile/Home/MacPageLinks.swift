import SwiftUI

/// The two rows at the foot of a paired Mac's page on iOS, in a group of their own: Rename, which opens the Mac's own
/// editor of its name and icon, a sheet on a phone, and Forget This Mac in red, which asks first, as in Settings.
struct MacPageLinks: View {
  let links: MacLinksState
  /// The page's Mac, by its row's id.
  let id: String
  /// The editor of a Mac's name and icon, while this Mac is changed from its page.
  let editor: MacEditorState?
  let send: (MobileEvent) -> Void
  // The Mac whose Forget was tapped, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    FormGroup(look: .sheet, rowsLead: .nothing) {
      Button {
        send(.main(.edit(.mac(id), .onPage)))
      } label: {
        FormRow(title: links.rename) {
          Image(systemName: "chevron.right")
            .font(Typography.chevron)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
        }
        .contentShape(.rect)
      }
      .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
      .macEditor(editor, for: .mac(id), at: .onPage, arrowEdge: .bottom) { send(.main(.editor($0))) }
      ActionRow(title: links.forgetMac, isDestructive: true) { forgetting = links.mac }
    }
    .forgetQuestion($forgetting, forget: links.forget) { send(.settings($0)) }
  }
}

#if DEBUG
  #Preview("Rename and Forget This Mac, light and dark") {
    LightAndDark {
      MacPageLinks(links: PreviewStates.macLinks, id: "Office", editor: nil) { _ in }
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
