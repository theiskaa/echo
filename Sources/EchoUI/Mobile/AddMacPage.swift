import SwiftUI

/// The page for adding a Mac on iOS, and what shows while none is known: one column down the page's ground, from its
/// top. It opens as the Mac's empty page does (``PageIntro``), with Share for where to get Echo for the Mac. Under that
/// stand the field for this device's name until it first pairs, Scan for the code a Mac shows, the Macs found on this
/// network, each with Pair, under a title that ends in Look Again, and the field for a Mac's Tailscale name or address
/// with Pair. The page is iOS's
/// own because pairing starts on it: the Mac's empty page only leads to Setup, and the Macs it finds are rows of its
/// sidebar. Each of its parts is a view the Mac draws with too.
struct AddMacPage: View {
  let page: AddMacPageState
  let send: (MobileEvent) -> Void
  private let look = FormLook.page
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    VStack(spacing: SheetLayout.sectionGap) {
      PageIntro(title: page.title, detail: page.getEcho) {
        if let link = page.link {
          ShareLink(page.share, item: link)
        }
      }
      if let naming = page.naming {
        NameField(field: naming, send: send)
      }
      scan
      network
      tailscale
    }
    .frame(maxWidth: SheetLayout.column)
    .padding(.top, SheetLayout.columnTop)
    .padding(.bottom, Spacing.xl)
  }

  // Scan, or in its place why Echo can't use the camera, with Open Settings where the person can turn it on.
  @ViewBuilder private var scan: some View {
    if let scan = page.scan {
      FormGroup(title: scan.title, footnote: scan.footnote, look: look) {
        if let note = scan.note {
          NoteRow(text: note, action: scan.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
        } else {
          FormRow(symbol: "qrcode.viewfinder", title: scan.code) {
            Button(scan.title) { send(.scan(.open)) }
              .buttonStyle(.capsule(.primary, .small))
              .accessibilityHint(scan.code)
          }
        }
      }
    }
  }

  private var network: some View {
    FormGroup(title: page.network, footnote: page.nearby, look: look, action: lookAgain) {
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
        NoteRow(text: localNetwork, action: FormAction(title: page.openSettings) { send(.openSystemSettings) })
      }
      if let noNew = page.noNew {
        NoteRow(text: noNew)
      }
    }
  }

  private var lookAgain: FormAction? {
    page.lookAgain.map { FormAction(title: $0) { send(.main(.lookAgain)) } }
  }

  // The words under the Tailscale field. At an accessibility size the example address in them is longer than a line
  // and would break inside a part, so there it breaks after one of its dots; at other sizes a line holds it whole.
  private var typedHint: String {
    textSize.isAccessibilitySize ? page.typedHint.breakingAtDots : page.typedHint
  }

  private var tailscale: some View {
    FormGroup(title: page.tailscale, footnote: typedHint, look: look) {
      FormRow(symbol: "globe") {
        TextField(
          page.typedHint,
          text: Binding(get: { page.typed }, set: { send(.typed($0)) }),
          prompt: Text(page.typedPlaceholder)
        )
        .rowField()
        .onSubmit { send(.pairTyped) }
      } trailing: {
        Button(page.pair) { send(.pairTyped) }
          .buttonStyle(.capsule(.primary, .small))
          .disabled(!page.canPairTyped)
      }
    }
    .modifier(ClearOfKeyboard())
  }
}

#if DEBUG
  #Preview("Found, looking, none, a name typed and only paired") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.addMacPages, id: \.name) { sample in
          PageScroll(alignment: .top) {
            AddMacPage(page: sample.state) { _ in }
          }
          .frame(width: 720, height: 720)
          .background(Palette.page)
          Divider()
        }
      }
    }
    .frame(height: 800)
  }

  #Preview("With Scan, and with the camera off, in a narrow room") {
    HStack(spacing: 0) {
      ForEach(PreviewStates.addMacScans, id: \.name) { sample in
        PageScroll(alignment: .top) {
          AddMacPage(page: sample.state) { _ in }
        }
        .frame(width: 390, height: 720)
        .background(Palette.page)
      }
    }
  }

  #Preview("Found, dark, in a narrow room") {
    PageScroll(alignment: .top) {
      AddMacPage(page: PreviewStates.addMacFound) { _ in }
    }
    .frame(width: 390, height: 720)
    .background(Palette.page)
    .preferredColorScheme(.dark)
  }
#endif
