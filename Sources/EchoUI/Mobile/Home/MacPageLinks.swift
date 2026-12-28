import SwiftUI

/// The two rows at the foot of a paired Mac's page on iOS, in a group of their own: Rename, which opens the Mac's own
/// editor of its name and icon, a sheet on a phone, and Forget This Device in red, which asks first, as its row's menu
/// does. Why a Forget failed stands under them, and its page scrolls to it.
struct MacPageLinks: View {
  let links: MacLinksState
  /// The page's Mac, by its row's id.
  let id: String
  /// The editor of a Mac's name and icon, while this Mac is changed from its page.
  let editor: MacEditorState?
  let send: (MobileEvent) -> Void
  @Environment(\.horizontalSizeClass) private var widthClass
  // Forget This Device once tapped, while its question is up.
  @State private var forgetting: MacForgetState?
  // The rows' place in the page, which scrolls to it once a Forget failed.
  @State private var place = UUID()

  var body: some View {
    FormGroup(footnote: links.failure, look: .sheet, rowsLead: .nothing) {
      Button {
        send(.main(.edit(.mac(id), .onPage)))
      } label: {
        FormRow(title: links.rename) {
          EmptyView()
        }
        .leadingOn()
        .contentShape(.rect)
      }
      .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
      .macEditor(editor, for: .mac(id), at: .onPage, arrowEdge: .bottom, oneColumn: widthClass == .compact) {
        send(.main(.editor($0)))
      }
      ActionRow(title: links.forget.title, isDestructive: true) { forgetting = links.forget }
    }
    .forgetQuestion($forgetting) { send(.settings($0)) }
    .id(place)
    .preference(key: FocusedRowField.self, value: links.failure == nil ? nil : place)
  }
}

#if DEBUG
  #Preview("Rename and Forget This Device, light and dark") {
    LightAndDark {
      MacPageLinks(links: PreviewStates.macLinks, id: "Office", editor: nil) { _ in }
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
