import SwiftUI

/// The page for adding a Mac on iOS, and what shows while none is known: one column down the page's ground, clear of
/// the room's sides, which scrolls when it is taller than its room. It opens as the Mac's empty page does
/// (``PageIntro``), with Share for where to get Echo for the Mac. Under that stand the field for this device's name
/// until it first pairs, the Macs found on this network, each with Pair, under a title that ends in Look Again, and
/// the field for a Mac's Tailscale name or address with Pair. The page is iOS's own because pairing starts on it: the
/// Mac's empty page only leads to Setup, and the Macs it finds are rows of its sidebar. Each of its parts is a view
/// the Mac draws with too.
struct AddMacPage: View {
  let page: AddMacPageState
  let send: (MobileEvent) -> Void
  private let look = FormLook.page

  var body: some View {
    ScrollView {
      VStack(spacing: MobileLayout.sectionGap) {
        PageIntro(title: page.title, detail: page.getEcho) {
          if let link = page.link {
            ShareLink(page.share, item: link)
          }
        }
        if let naming = page.naming {
          NameField(field: naming, send: send)
        }
        network
        tailscale
      }
      .frame(maxWidth: MobileLayout.column)
      .padding(.horizontal, Spacing.xl)
      .padding(.top, MobileLayout.columnTop)
      .padding(.bottom, Spacing.xl)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
  }

  private var network: some View {
    FormGroup(title: page.network, footnote: page.nearby, look: look, action: page.lookAgain) {
      send(.main(.lookAgain))
    } content: {
      if page.isLooking {
        LookingRow(title: page.lookingTitle, inset: look.rowInset.leading, height: look.rowHeight)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      ForEach(page.macs) { mac in
        FormRow(symbol: mac.symbol, title: mac.name, detail: mac.detail, dot: mac.dot?.color) {
          Button(page.pair) { send(.main(.open(id: mac.id))) }
            .buttonStyle(.capsule(.primary, .small))
            .disabled(!mac.canOpen)
        }
      }
      if let localNetwork = page.localNetwork {
        NoteRow(text: localNetwork, action: page.openSettings) { send(.openSystemSettings) }
      }
      if let noNew = page.noNew {
        NoteRow(text: noNew)
      }
    }
  }

  private var tailscale: some View {
    FormGroup(title: page.tailscale, footnote: page.typedHint, look: look) {
      FormRow(symbol: "globe") {
        TextField(
          page.typedHint,
          text: Binding(get: { page.typed }, set: { send(.typed($0)) }),
          prompt: Text(page.typedPlaceholder)
        )
        .textFieldStyle(.plain)
        .autocorrectionDisabled()
        .font(Typography.body)
        .onSubmit { send(.pairTyped) }
      } trailing: {
        Button(page.pair) { send(.pairTyped) }
          .buttonStyle(.capsule(.primary, .small))
          .disabled(!page.canPairTyped)
      }
    }
  }
}

#if DEBUG
  #Preview("Found, looking, none, a name typed and only paired") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.addMacPages, id: \.name) { sample in
          AddMacPage(page: sample.state) { _ in }
            .frame(width: 720, height: 720)
            .background(Palette.page)
          Divider()
        }
      }
    }
    .frame(height: 800)
  }

  #Preview("Found, dark, in a narrow room") {
    AddMacPage(page: PreviewStates.addMacFound) { _ in }
      .frame(width: 390, height: 720)
      .background(Palette.page)
      .preferredColorScheme(.dark)
  }
#endif
