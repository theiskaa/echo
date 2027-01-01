import SwiftUI

/// A visit's note on the page on iOS, while it has no picture: connecting, with Echo's mark and its rings, or a
/// message, with the Mac on a tile as on its page; under either the message's words (``MessageWords``), its title a
/// heading. On a phone what goes on from here stands at the page's foot, always in one place, under the thumb; in a
/// wider window it stands under the words, a code's two answers right under the code, as wide as it. Where text is at
/// an accessibility size a phone keeps it in sight there, and only what is over it scrolls. What to do on the other Mac
/// first stands before it, in steps. It is one note in one place (``NoteStand``): as connecting gives way to how it
/// ended, and Try Again brings connecting back, the figure changes in its room, the words cross-fade, and what is under
/// them fades in or out below, all on one move, so nothing above the words moves. With Reduce Motion it only fades. It
/// scrolls where it is taller than its room, and stands above a fold across the room. On a phone held sideways, whose
/// room is too low for one under the other, and either side of a fold down the middle, the Mac and the words stand at
/// the leading side and what the note has under them beside them: a locked Mac's password field, or the code over its
/// two answers, or the steps over what goes on from them, so each shows whole with nothing to scroll.
struct VisitNotePage: View {
  let note: ViewerMessage
  let send: (ViewerEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.verticalSizeClass) private var heightClass
  @Environment(\.horizontalSizeClass) private var widthClass
  @Environment(\.dynamicTypeSize) private var typeSize
  // Kept here, as turning the phone puts the field elsewhere on the page; let go of once the field goes.
  @State private var draft = ""
  // When the note's buttons last became others.
  @State private var footChanged = ContinuousClock.now

  var body: some View {
    GeometryReader { room in
      if holdsFoot(in: room) {
        VStack(spacing: 0) {
          GeometryReader { room in
            scroll(in: room, foot: false)
              .modifier(ScrollEdges(most: ViewerLayout.noteFade))
          }
          if hasFoot {
            foot
              .transition(.opacity)
          }
        }
      } else {
        scroll(in: room, foot: hasFoot)
      }
    }
    .environment(\.unlockDraft, $draft)
    .onChange(of: note.unlock == nil) { _, gone in
      if gone {
        draft = ""
      }
    }
    .onChange(of: [note.action?.event, note.secondary?.event]) {
      footChanged = .now
    }
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: note)
    .modifier(MessageEscape(escape: note.escape, send: send))
  }

  private func scroll(in room: GeometryProxy, foot: Bool) -> some View {
    ScrollView {
      stand(in: room, foot: foot)
    }
    .scrollBounceBehavior(.basedOnSize)
    .modifier(RevealsField())
  }

  // Over its tail, in the room above any fold across it or past one down it; or, in a short room or across a fold down
  // the middle, beside what it has under its words: a locked Mac's field, or a code or steps over the buttons.
  @ViewBuilder private func stand(in room: GeometryProxy, foot showsFoot: Bool) -> some View {
    let divisions = room.reserved(divisionsOnly: true)
    let isLow = heightClass == .compact
    let isBeside = ViewerLayout.noteBeside(
      note,
      compactHeight: isLow,
      oneColumn: widthClass == .compact,
      width: room.size.width,
      divisions: divisions
    )
    if isBeside {
      beside(room: room.size, divisions: divisions)
    } else {
      let height = ViewerLayout.noteRoom(room.size.height, clear: divisions)
      let showsFigure = ViewerLayout.noteShowsFigure(
        note,
        height: height,
        largeText: typeSize.isAccessibilitySize
      )
      NoteLayout(room: height) {
        figure
          .frame(width: ViewerLayout.noteFigure, height: showsFigure ? ViewerLayout.noteFigure : .zero)
          .padding(.bottom, showsFigure ? MainLayout.connectingGap : .zero)
          .opacity(showsFigure ? 1 : 0)
        told
        if showsFoot {
          foot
            .transition(.opacity)
        }
      }
      .multilineTextAlignment(.center)
      .modifier(PastFold())
    }
  }

  // The words, then what to do on the Mac first, where there is any, before what goes on from here.
  private var told: some View {
    VStack(spacing: 0) {
      words
        .frame(maxWidth: ViewerLayout.messageWidth)
        .padding(.horizontal, HomeLayout.inset)
      if !note.steps.isEmpty {
        MacSteps(steps: note.steps, ground: Colors.visitCard)
          .frame(maxWidth: ViewerLayout.noteFootWidth)
          .padding(.horizontal, HomeLayout.inset)
          .padding(.top, Spacing.xl)
          .transition(.opacity)
        if !hasFoot, hasActions {
          MessageActions(message: note, send: send)
            .padding(.top, Spacing.xl)
            .transition(.opacity)
        }
      }
    }
  }

  // The Mac, where the note shows one, with its words beside it at the leading edge, so they take no more height than
  // a phone held sideways has, and what the note has under them beside them; each as wide as the other, so a fold in
  // the middle falls in the gap between them, and each in the middle of its half there.
  private func beside(room: CGSize, divisions: [CGRect]) -> some View {
    let half: CGFloat? = KeyRowParting.fold(divisions, width: room.width) == nil ? nil : .infinity
    return HStack(spacing: ViewerLayout.besideGap(clear: divisions)) {
      HStack(spacing: Spacing.l) {
        if hasFigure {
          figure
        }
        MessageWords(message: note, alignment: .leading, tail: false, send: send)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: ViewerLayout.besideColumn, alignment: .leading)
      .frame(maxWidth: half)
      more
        .multilineTextAlignment(.center)
        .frame(maxWidth: ViewerLayout.besideColumn)
        .frame(maxWidth: half)
    }
    .padding(.horizontal, HomeLayout.inset)
    .frame(maxWidth: .infinity, minHeight: room.height)
  }

  // Whether a figure stands beside the words, Echo's mark while connecting or the Mac: none where text is so large that
  // the words need the column.
  private var hasFigure: Bool {
    (note.isBusy || note.device != nil) && !typeSize.isAccessibilitySize
  }

  // What stands beside the words: a locked Mac's field, or the code or the steps over what goes on from them, each as
  // wide as their column.
  private var more: some View {
    VStack(spacing: ViewerLayout.besideStack) {
      if let unlock = note.unlock {
        UnlockField(entry: unlock, send: send)
      }
      if let code = note.code {
        MessageCode(code: code, fills: true)
      }
      if !note.steps.isEmpty {
        MacSteps(steps: note.steps, ground: Colors.visitCard)
      }
      if hasActions {
        MessageActions(message: note, atFoot: true, send: go)
      }
    }
  }

  // Whether what goes on from here stands at the page's foot: on a phone, where the message has any.
  private var hasFoot: Bool {
    widthClass == .compact && hasActions
  }

  // Whether what goes on from here stays at a phone's foot as the rest scrolls, whether or not there is any: where
  // text is so large that it would be past it. Not beside the words, nor where a fold across the room is what it
  // stands above, nor under a locked Mac's password field, which the keyboard leaves no room for both.
  private func holdsFoot(in room: GeometryProxy) -> Bool {
    widthClass == .compact && typeSize.isAccessibilitySize && heightClass != .compact && note.unlock == nil
      && room.reserved(divisionsOnly: true).isEmpty
  }

  // Whether it asks about a code with the room of a page as wide as an iPad's.
  private var asks: Bool {
    widthClass != .compact && note.code != nil
  }

  private var hasActions: Bool {
    note.action != nil || note.secondary != nil
  }

  private var foot: some View {
    MessageActions(message: note, atFoot: true, send: go)
      .frame(maxWidth: ViewerLayout.noteFootWidth)
      .padding(.horizontal, HomeLayout.inset)
      .padding(.top, Spacing.xl)
      .padding(.bottom, ViewerLayout.noteFootBottom)
      .geometryGroup()
  }

  // The note's buttons take each other's place, so the second tap of a double one is not the answer to what came
  // under it.
  private func go(_ event: ViewerEvent) {
    if footChanged.duration(to: .now) > ViewerLayout.footSettles {
      send(event)
    }
  }

  // Echo's mark, or the Mac on its tile. What happened is in the title and in the bar, so the tile has no badge.
  private var figure: some View {
    NoteFigure(note: note, badge: nil, figure: .page, ground: .clear)
  }

  // The words move as one: each line on its own slid its title over the line under it as the page came in.
  private var words: some View {
    MessageWords(message: note, actions: !hasFoot && note.steps.isEmpty, asks: asks, send: send)
      .fixedSize(horizontal: false, vertical: true)
      .geometryGroup()
  }
}

#if DEBUG
  #Preview("Connecting, can't reach and still connecting, light and dark") {
    LightAndDark {
      HStack(spacing: 0) {
        ForEach([PreviewStates.connecting, PreviewStates.cantReach, PreviewStates.stillConnecting], id: \.title) {
          VisitNotePage(note: $0.asPage.message) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
            .background(Colors.page)
        }
      }
    }
  }

  #Preview("Asking about the code and ended at the largest text, on a small phone, light and dark") {
    LightAndDark {
      HStack(spacing: 0) {
        ForEach([PreviewStates.mobileCompare, PreviewStates.ended], id: \.title) {
          VisitNotePage(note: $0) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 3 / 2)
        }
      }
      .background(Colors.page)
      .environment(\.horizontalSizeClass, .compact)
      .dynamicTypeSize(.accessibility5)
    }
  }

  #Preview("The Mac must forget this device first, light and dark") {
    LightAndDark {
      VisitNotePage(note: PreviewStates.mobileLostPairing.asPage.message) { _ in }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
        .background(Colors.page)
        .environment(\.horizontalSizeClass, .compact)
    }
  }

  #Preview("A locked Mac on a phone held sideways, ready and still locked, light and dark") {
    LightAndDark {
      VStack(spacing: 0) {
        VisitNotePage(note: PreviewStates.lockedUnlock) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth / 2)
        VisitNotePage(note: PreviewStates.lockedUnlockStill) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth / 2)
      }
      .environment(\.verticalSizeClass, .compact)
      .background(Colors.page)
    }
  }

  #Preview("The code and the steps on a phone held sideways, light and dark") {
    LightAndDark {
      VStack(spacing: 0) {
        VisitNotePage(note: PreviewStates.mobileCompare) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
        VisitNotePage(note: PreviewStates.mobileLostPairing.asPage.message) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
      }
      .environment(\.verticalSizeClass, .compact)
      .environment(\.horizontalSizeClass, .compact)
      .background(Colors.page)
    }
  }
#endif
