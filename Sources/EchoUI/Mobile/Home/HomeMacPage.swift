import SwiftUI

/// A Mac's page as the home on iOS opens it: the Mac on a tile as on the home's rows, its name and where it stands
/// after its row's dot, then what to do on a Mac that isn't sharing, or this device's name until it first pairs, the
/// button that opens the Mac, as wide as the page but for the small one that takes control beside it
/// (``ControlCircle``), or under it where text is at an accessibility size (``ControlButton``), and what opening it
/// asks. Under them, in groups, that Local Network is off for Echo and how to reach the Mac away from home, while
/// either keeps it out of reach, a paired Mac's facts, and the rows that rename and forget it. Its top stands where the
/// page puts it whatever the Mac's news is; what comes and goes, comes and goes below the button, but for how to turn
/// sharing on, which goes before it. Where the Mac may not be the one paired a card says so in the button's place
/// (``OtherKeyCard``), and nothing on the page is blue. In a low room, as on a phone held sideways, the Mac and its
/// button stand at the leading side and everything else about it beside them, the steps first
/// (``MobileMacPageState/standsBeside(lowRoom:width:largeText:)``), so its facts show with nothing to scroll; until
/// this device first pairs, its name and the button that sends it stand there together, under the steps.
struct HomeMacPage: View {
  let shown: MobileMacPageState
  /// The room's width; zero where it isn't measured, which stands the page in one column.
  var width = CGFloat.zero
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.verticalSizeClass) private var heightClass
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    Group {
      if shown.standsBeside(lowRoom: heightClass == .compact, width: width, largeText: textSize.isAccessibilitySize) {
        HStack(alignment: .top, spacing: Spacing.xxxl) {
          VStack(alignment: .leading, spacing: Spacing.l) {
            head(.leading, words: .leading)
              .accessibilitySortPriority(2)
            if !shown.actsInWideColumn {
              action(steps: false)
            }
          }
          .frame(width: HomeLayout.emptyBeside, alignment: .leading)
          VStack(spacing: Spacing.l) {
            steps
              .accessibilitySortPriority(1)
            if shown.actsInWideColumn {
              action(steps: false)
            }
            about
              .accessibilitySortPriority(-1)
          }
          .frame(maxWidth: MainLayout.pageWidth)
        }
        // VoiceOver reads the Mac, the steps, the button and then the rest, as it does with one over the other.
        .accessibilityElement(children: .contain)
      } else {
        VStack(spacing: HomeLayout.sectionGap) {
          head(.center, words: .center, showsBadge: heightClass != .compact)
            .padding(.bottom, Spacing.xs)
          action(steps: true)
          about
        }
        .frame(maxWidth: MainLayout.pageWidth)
      }
    }
    .padding(.bottom, Spacing.xl)
    // Another Mac chosen beside its list shows at once: only news about the one shown moves.
    .animation(nil, value: shown.page.id)
    // Where the Mac stands changes in place: its line, what is asked or said before its button, and what is
    // under it.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.page.line)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.page.note)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.steps)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.otherKey)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.away)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: shown.localNetwork)
  }

  // The card that says the Mac may not be the one paired, or the button that opens it with what goes with it.
  @ViewBuilder private func action(steps: Bool) -> some View {
    if let note = shown.otherKey {
      OtherKeyCard(note: note) { send(.main(.open(id: shown.page.id))) }
        .transition(.opacity)
    } else {
      open(steps: steps)
        .padding(.bottom, Spacing.xs)
        .transition(.opacity)
    }
  }

  // What to do on a Mac that isn't sharing.
  @ViewBuilder private var steps: some View {
    if !shown.steps.isEmpty {
      MacSteps(steps: shown.steps)
        .transition(.opacity)
    }
  }

  // What keeps the Mac out of reach, Local Network off for Echo and no way to it away from home, a paired Mac's facts,
  // and the rows that rename and forget it.
  @ViewBuilder private var about: some View {
    if let note = shown.localNetwork {
      LocalNetworkNote(note: note, send: send)
        .transition(.opacity)
    }
    if let away = shown.away {
      FormGroup(look: .sheet) {
        FormRow(title: away.title, detail: away.detail) {
          Button(away.addByName) { send(.scan(.typeName)) }
            .buttonStyle(.capsule(.quiet, .small))
        }
        .endingWide()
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

  // The Mac, its name and where it stands: centred over the page, and from the leading side beside it. Over the page on
  // a phone held sideways the Mac isn't drawn, so what opens it stands in sight.
  private func head(
    _ alignment: HorizontalAlignment,
    words: TextAlignment,
    showsBadge: Bool = true
  ) -> some View {
    VStack(alignment: alignment, spacing: Spacing.xs) {
      if showsBadge {
        DeviceBadge(
          device: shown.page.symbol,
          badge: nil,
          figure: .page,
          ground: Colors.listGround,
          faded: shown.page.isDimmed
        )
        .padding(.bottom, Spacing.m)
      }
      Text(shown.page.name)
        .font(Typography.pageTitle)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
      StateLine(detail: shown.page.line, dot: shown.page.dot?.color)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .contentTransition(.opacity)
    }
    .multilineTextAlignment(words)
  }

  // At an accessibility size the button's words need the width, so taking control has a button of its own under it.
  private var showsControl: Bool {
    shown.control != nil && !textSize.isAccessibilitySize
  }

  // What is asked over the button, the button, and the note under it, which come clear of the keyboard together; the
  // steps over them unless they stand beside.
  private func open(steps: Bool) -> some View {
    VStack(spacing: Spacing.m) {
      if steps {
        self.steps
          .padding(.bottom, Spacing.xs)
      }
      if let naming = shown.naming {
        NameField(field: naming, send: send)
      }
      HStack(spacing: Spacing.s) {
        Button {
          send(.main(.open(id: shown.page.id)))
        } label: {
          ActionLabel(words: shown.page.open, symbol: shown.openSymbol)
        }
        .buttonStyle(CapsuleButtonStyle(kind: .primary, size: .page, outline: .pill(fills: true)))
        .accessibilityLabel(shown.openSpoken ?? shown.page.open)
        .disabled(!shown.page.canOpen)
        if showsControl, let control = shown.control {
          ControlCircle(name: control) { send(.openControlling(shown.page.id)) }
            .transition(.opacity)
        }
      }
      if textSize.isAccessibilitySize, let control = shown.control {
        ControlButton(name: control) { send(.openControlling(shown.page.id)) }
          .transition(.opacity)
      }
      if let note = shown.page.note {
        EvenWords(note)
          .font(Typography.small)
          .foregroundStyle(Colors.secondaryLabel)
          .multilineTextAlignment(.center)
          .transition(.opacity)
      }
    }
    .modifier(ClearOfKeyboard())
  }
}

#if DEBUG
  #Preview("On a phone held sideways, a paired Mac's page, one not sharing and one not yet paired, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeMacPage(shown: PreviewStates.mobilePage, width: PreviewStates.phoneWidth * 2) { _ in }
        HomeMacPage(shown: PreviewStates.mobileNotSharingPage, width: PreviewStates.phoneWidth * 2) { _ in }
        HomeMacPage(shown: PreviewStates.mobileUnpairedPage, width: PreviewStates.phoneWidth * 2) { _ in }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth * 2)
      .background(Colors.listGround)
      .environment(\.verticalSizeClass, .compact)
    }
  }

  #Preview("A paired Mac's page, one offline and one out of reach with Local Network off, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeMacPage(shown: PreviewStates.mobilePage) { _ in }
        HomeMacPage(shown: PreviewStates.mobileOfflinePage) { _ in }
        HomeMacPage(shown: PreviewStates.mobileLocalNetworkOffPage) { _ in }
      }
      .padding()
      .background(Colors.listGround)
    }
  }
#endif
