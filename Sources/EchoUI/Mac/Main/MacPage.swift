import SwiftUI

/// A Mac's page in the Mac's card: the Mac drawn large, thin and grey, with its state on its corner, its name with the
/// pencil that changes it and its icon, how it is reached or where it stands, the button that opens it, or looks again
/// for one that is offline or not shared, and under it what differs from Mac to Mac: a note, when the Mac was last
/// opened and where it is reached, and Forget…, last. Where it is offline or out of reach only the drawing is faded.
/// iOS draws its own (``HomeMacPage``).
struct MacPage: View {
  let page: MacPageState
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.statusColor) private var status

  var body: some View {
    MacPageStand {
      VStack(spacing: MainLayout.pageGap) {
        DeviceBadge(
          device: page.symbol,
          badge: page.badge,
          figure: .page,
          ground: Colors.page,
          faded: page.isDimmed
        )
        VStack(spacing: Spacing.xs) {
          name
          StateLine(detail: page.line, dot: page.dot?.color(status: status))
            .font(Typography.body)
            .foregroundStyle(Colors.secondaryLabel)
            .contentTransition(.opacity)
        }
        .padding(.top, MainLayout.pageTitleGap)
        button
          .padding(.top, MainLayout.openGap)
        if let note = page.note {
          EvenWords(note)
            .font(Typography.small)
            .foregroundStyle(Colors.secondaryLabel)
            .frame(maxWidth: MainLayout.pageWidth)
        }
        if let facts = page.facts {
          MacPageFacts(facts: facts)
            .padding(.top, MainLayout.openGap)
        }
        if let forget = page.forget {
          MacPageForget(forget: forget, send: send)
            .padding(.top, Spacing.xs)
        }
      }
    }
    .multilineTextAlignment(.center)
    // Where the Mac stands changes in place: its line, its badge and the note under Open.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.line)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.note)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.isDimmed)
    // Another Mac's page is a new one, so a choice shows at once.
    .id(page.choiceID)
  }

  private var name: some View {
    Text(page.name)
      .font(Typography.pageTitle)
      .lineLimit(1)
      .named(page.name)
      .accessibilityAddTraits(.isHeader)
      // As much room before the name as the pencil takes after it, so the name is in the page's middle.
      .padding(.horizontal, ControlLayout.smallButton + MainLayout.pencilGap)
      .overlay(alignment: .trailing) {
        if let edit = page.edit {
          Button {
            send(.edit(.mac(page.id), .onPage))
          } label: {
            Image(systemName: "pencil")
          }
          .buttonStyle(.circle(.quiet, .small))
          .named(edit)
          .macEditor(page.editor, for: .mac(page.id), at: .onPage, arrowEdge: .trailing) { send(.editor($0)) }
        }
      }
  }

  // Open, with the key that presses it, or Look Again in its place.
  @ViewBuilder private var button: some View {
    if let look = page.look {
      LookAgainButton(look: look) { send(.lookAgain) }
    } else {
      Button {
        send(.open(id: page.id))
      } label: {
        HStack(spacing: Spacing.xs) {
          Text(page.open)
          Image(systemName: "return")
            .font(Typography.small.weight(.semibold))
            .accessibilityHidden(true)
        }
      }
      .buttonStyle(.capsule(.primary, .page))
      .disabled(!page.canOpen)
    }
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
