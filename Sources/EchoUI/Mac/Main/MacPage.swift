import SwiftUI

/// A Mac's page in the Mac's card: the Mac drawn large, thin and grey, with its state on its corner, its name with the
/// pencil that changes it and its icon, how it is reached or where it stands, the button that opens it, a note under
/// it, when the Mac was last opened and where it is reached, and Forget…, last. An offline Mac's page is faded. iOS
/// draws its own (``HomeMacPage``).
struct MacPage: View {
  let page: MacPageState
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: MainLayout.pageGap) {
      DeviceBadge(
        device: page.symbol,
        badge: page.badge,
        figure: .page,
        ground: Colors.page,
        faded: page.isDimmed
      )
      Text(page.name)
        .font(Typography.pageTitle)
        .accessibilityAddTraits(.isHeader)
        // Beside the name without moving it off the page's middle.
        .overlay(alignment: .trailing) {
          if let edit = page.edit {
            Button {
              send(.edit(.mac(page.id), .onPage))
            } label: {
              Image(systemName: "pencil")
            }
            .buttonStyle(.circle(.quiet, .small))
            .help(edit)
            .accessibilityLabel(edit)
            .macEditor(page.editor, for: .mac(page.id), at: .onPage, arrowEdge: .trailing) { send(.editor($0)) }
            .offset(x: ControlLayout.smallButton + MainLayout.pencilGap)
          }
        }
        .padding(.top, MainLayout.pageTitleGap)
      if let line = page.line {
        StateLine(detail: line, dot: page.dot?.color)
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .contentTransition(.opacity)
      }
      Button(page.open) {
        send(.open(id: page.id))
      }
      .buttonStyle(.capsule(.primary, .page))
      .disabled(!page.canOpen)
      .padding(.top, MainLayout.openGap)
      if let note = page.note {
        Text(note)
          .font(Typography.small)
          .foregroundStyle(.tertiary)
      }
      if let facts = page.facts {
        MacPageFacts(facts: facts)
          .padding(.top, Spacing.s)
      }
      if let forget = page.forget {
        MacPageForget(forget: forget, send: send)
          .padding(.top, Spacing.xs)
      }
    }
    .multilineTextAlignment(.center)
    .opacity(page.isDimmed ? MainLayout.dimmed : 1)
    // Where the Mac stands changes in place: its line, its badge and the note under Open.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.line)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.note)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.isDimmed)
    .pageFrame()
  }
}

#if DEBUG
  @MainActor private func macPages() -> some View {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.macPages, id: \.name) { page in
          MacPage(page: page) { _ in }
            .frame(width: 640, height: 400)
            .background(Colors.card)
          Divider()
        }
      }
    }
    .frame(height: 800)
  }

  #Preview("Every Mac") {
    macPages()
  }

  #Preview("Every Mac, dark") {
    macPages()
      .preferredColorScheme(.dark)
  }
#endif
