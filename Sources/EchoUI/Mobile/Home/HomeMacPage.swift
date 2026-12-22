import SwiftUI

/// A Mac's page as the home on iOS opens it: the Mac on a tile as on the home's rows, its name and where it stands
/// after its row's dot, then what to do on a Mac that isn't sharing, or this device's name until it first pairs, the
/// button that opens the Mac, as wide as the page, and what opening it asks. Under them, in groups, how to reach it
/// away from home, a paired Mac's facts, and the rows that rename and forget it. Its top stands where the page puts it
/// whatever the Mac's news is; what comes and goes, comes and goes below the button, but for how to turn sharing on,
/// which goes before it. Where the Mac may not be the one paired a card says so in the button's place
/// (``OtherKeyCard``), and nothing on the page is blue.
struct HomeMacPage: View {
  let shown: MobileMacPageState
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: Spacing.l) {
      head
        .padding(.bottom, Spacing.xs)
      if let note = shown.otherKey {
        OtherKeyCard(note: note) { send(.main(.open(id: shown.page.id))) }
          .transition(.opacity)
      } else {
        open
          .padding(.bottom, Spacing.xs)
          .transition(.opacity)
      }
      if let away = shown.away {
        FormGroup(look: .sheet) {
          FormRow(title: away.title, detail: away.detail) {
            Button(away.addByName) { send(.main(.select(.add))) }
              .buttonStyle(.capsule(.quiet, .small))
          }
        }
        .transition(.opacity)
      }
      if let facts = shown.facts {
        MacFacts(facts: facts, send: send)
      }
      if let links = shown.links {
        MacPageLinks(links: links, id: shown.page.id, editor: shown.page.editor, send: send)
      }
    }
    .frame(maxWidth: MainLayout.pageWidth)
    .padding(.bottom, Spacing.xl)
    // Where the Mac stands changes in place: its line, what is asked or said before its button, and what is
    // under it.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.page.line)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.page.note)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.steps)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.otherKey)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.away)
  }

  // The Mac, its name and where it stands, centred.
  private var head: some View {
    VStack(spacing: Spacing.xs) {
      DeviceBadge(
        device: shown.page.symbol,
        badge: nil,
        figure: .page,
        ground: Colors.listGround,
        faded: shown.page.isDimmed
      )
      .padding(.bottom, Spacing.m)
      Text(shown.page.name)
        .font(Typography.pageTitle)
        .accessibilityAddTraits(.isHeader)
      if let line = shown.page.line {
        StateLine(detail: line, dot: shown.page.dot?.color)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .contentTransition(.opacity)
      }
    }
    .multilineTextAlignment(.center)
  }

  // What is asked over the button, the button, and the note under it, which come clear of the keyboard together.
  private var open: some View {
    VStack(spacing: Spacing.m) {
      if !shown.steps.isEmpty {
        HomeSteps(steps: shown.steps)
          .padding(.bottom, Spacing.xs)
          .transition(.opacity)
      }
      if let naming = shown.naming {
        NameField(field: naming, send: send)
      }
      Button(shown.page.open) {
        send(.main(.open(id: shown.page.id)))
      }
      .buttonStyle(.capsule(.primary, .page, fills: true))
      .disabled(!shown.page.canOpen)
      if let note = shown.page.note {
        Text(note)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
          .transition(.opacity)
      }
    }
    .modifier(ClearOfKeyboard())
  }
}

#if DEBUG
  #Preview("A paired Mac's page and one offline, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeMacPage(shown: PreviewStates.mobilePage) { _ in }
        HomeMacPage(shown: PreviewStates.mobileOfflinePage) { _ in }
      }
      .padding()
      .background(Colors.listGround)
    }
  }
#endif
