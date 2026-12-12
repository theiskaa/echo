import SwiftUI

/// The two links at the foot of a paired Mac's page on iOS, side by side as plain words: Rename…, which opens the
/// Mac's own editor of its name and icon from there, a sheet on a phone, and Forget in red, which asks first, as in
/// Settings.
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
    HStack(spacing: Spacing.xl) {
      link(links.rename, ink: Color.secondary) { send(.main(.edit(.mac(id), .onPage))) }
        .macEditor(editor, for: .mac(id), at: .onPage, arrowEdge: .bottom) { send(.main(.editor($0))) }
      link(links.forget, ink: Palette.destructive) { forgetting = links.mac }
    }
    .forgetQuestion($forgetting, forget: links.forget) { send(.settings($0)) }
  }

  // Plain words that take a touch as tall as a button.
  private func link(_ title: String, ink: Color, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(title)
        .font(Typography.callout)
        .foregroundStyle(ink)
        .padding(.horizontal, Spacing.m)
        .frame(minHeight: ControlLayout.largeButton)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}

#if DEBUG
  #Preview("Rename… and Forget, light and dark") {
    LightAndDark {
      MacPageLinks(links: PreviewStates.macLinks, id: "isswork", editor: nil) { _ in }
        .padding()
        .background(Palette.listGround)
    }
  }
#endif
