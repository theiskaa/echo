import SwiftUI

/// A Mac's page as the home on iOS opens it: the page the Mac shares, with what iOS adds in its two slots. Above Open
/// the name's field, as wide as the page once text is at an accessibility size, where a name is cut in less; below it
/// the away note, a paired Mac's facts, and the links that rename and forget it.
struct HomeMacPage: View {
  let shown: MobileMacPageState
  let send: (MobileEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    MacPage(
      page: shown.page,
      send: { send(.main($0)) },
      above: {
        if let naming = shown.naming {
          NameField(field: naming, send: send)
            .frame(maxWidth: textSize.isAccessibilitySize ? nil : MainLayout.nameField)
        }
      },
      below: {
        if let away = shown.away {
          FormGroup(look: .page) {
            NoteRow(text: away.text, action: FormAction(title: away.addByName) { send(.main(.select(.add))) })
          }
          .padding(.top, Spacing.s)
        }
        if let facts = shown.facts {
          MacFacts(facts: facts, send: send)
            .padding(.top, Spacing.m)
        }
        if let links = shown.links {
          MacPageLinks(links: links, id: shown.page.id, editor: shown.page.editor, send: send)
        }
      }
    )
  }
}

#if DEBUG
  #Preview("A paired Mac's page and one out of reach, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeMacPage(shown: PreviewStates.mobilePage) { _ in }
        HomeMacPage(shown: PreviewStates.mobileOfflinePage) { _ in }
      }
      .padding()
      .background(Palette.listGround)
    }
  }
#endif
