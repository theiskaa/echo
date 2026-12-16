import SwiftUI

/// A Mac's page on the page's ground, which on the Mac is the card: the Mac drawn large, thin and grey on the Mac and
/// on a tile as on the home's rows on iOS, with its state on its corner, its name with the pencil that changes it and
/// its icon, how it is reached or where it stands after its row's dot, what the device asks above the button that
/// opens it, the button, a note under it, what the device adds below, when the Mac was last opened and where it is
/// reached, and Forget…, last. An offline Mac's page is faded.
struct MacPage<Above: View, Below: View>: View {
  let page: MacPageState
  let send: (MainEvent) -> Void
  /// What stands above Open, as this device's name on iOS before it first pairs.
  @ViewBuilder let above: Above
  /// What stands below the note, as iOS's way to add a Mac it can't reach away.
  @ViewBuilder let below: Below
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: MainLayout.pageGap) {
      DeviceBadge(
        device: page.symbol,
        badge: page.badge,
        figure: .page,
        ground: Palette.page,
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
      // What is asked above Open, Open and the note under it, which come clear of the keyboard together.
      VStack(spacing: MainLayout.pageGap) {
        above
        Button(page.open) {
          send(.open(id: page.id))
        }
        .buttonStyle(.capsule(.primary, .page))
        .disabled(!page.canOpen)
        .padding(.top, MainLayout.openGap)
        if let note = page.note {
          Text(note)
            .font(Typography.small)
            .foregroundStyle(Palette.pageNote)
        }
      }
      .modifier(ClearOfKeyboard())
      below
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

extension MacPage where Above == EmptyView, Below == EmptyView {
  /// A Mac's page with nothing above Open or below its note.
  ///
  /// - Parameters:
  ///   - page: What it draws.
  ///   - send: Receives what the person does.
  init(page: MacPageState, send: @escaping (MainEvent) -> Void) {
    self.init(page: page, send: send) {
      EmptyView()
    } below: {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("Every Mac") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.macPages, id: \.name) { page in
          MacPage(page: page) { _ in }
            .frame(width: 640, height: 400)
            .background(Palette.card)
          Divider()
        }
      }
    }
    .frame(height: 800)
  }

  #Preview("Every Mac, dark") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.macPages, id: \.name) { page in
          MacPage(page: page) { _ in }
            .frame(width: 640, height: 400)
            .background(Palette.card)
          Divider()
        }
      }
    }
    .frame(height: 800)
    .preferredColorScheme(.dark)
  }
#endif
