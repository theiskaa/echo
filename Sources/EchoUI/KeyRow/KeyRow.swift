import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it, as the person arranged them (``KeyRowFit``), in three cards a gap apart: the left key's, Actions, the keys' with
/// More fixed at its end, and the tools', the arrows and the on-screen keyboard's key, each side card a circle as tall
/// as the row where one key stands alone, all on one centre line. Every key takes one cell, or its share of the
/// middle's room where its page leaves some, its face in one box, with room round its circle. Where every card fits
/// they stand together, centred, the keys from their card's start; where they don't, the side cards stand at the ends
/// and the middle's keys between them show whole, or scroll under a fade before More where they can't
/// (``KeyRowMiddle``), and at larger text, where the row may take two lines, they stand on a line of their own over the
/// side cards. More swaps the middle's keys for the shortcut keys in place, and back, the middle taking room for the
/// longer of the two so nothing round it moves, and the shorter spread over it
/// (``KeyRowFit/Layout/pageCell(swapped:)``); All Keys at their end opens the list of every key (``AllKeysPlace``).
/// `strip`, while there is one, stands right over the row, under the tip. The panel of the Mac's commands opens there
/// too while ⌘ is held (``CommandPanelView``), its commands and ⌘'s finger told in the row's own room, and the card of
/// the Mac's windows over the pad, or as wide as the cards (``WindowCard``), one drawer for the two (``KeysDrawer``).
/// While the person talks to type the glass of the three cards turns into a talk's ✕, its meter and its two keys that
/// type the words (``TalkCard``, ``TalkStand``), and what they say stands where the panel does, unless the pad or the
/// row's own line holds it, and in the strip's place too, which is out of sight as long wherever the words stand, its
/// room kept. Its keys are pressed as real keys (``KeyRowKeyFace``). While input doesn't go to the Mac its keys and tip
/// are dimmed and take no touch, a finger on the cards only told (``KeyRowDimmedTouch``), fading as input stops going
/// and comes back; the strip stays as it is. Where a fold runs down through the row, as on a Duo half open like a book,
/// the cards part at it, so no key sits on the crease where the row has the room (``KeyRowParting``). In Line the keys
/// that act on the Mac and not on the line are drawn quiet (``KeyRowCap``). A phone's or a folded Duo's row is this one
/// at their width.
struct KeyRow<Strip: View>: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  let strip: Strip?
  /// Whether that text was said, and so comes in a talk's place, once that is gone.
  var stripWasSaid = false
  /// Whether it may take two lines, in the height it is given then, as in its place under a picture.
  var stacks = false
  /// How far over it a fold it stands right under reaches, which the panel and the tip clear.
  var crease: CGFloat = 0
  /// The tallest its keys stand, where a fold down through it holds them shorter
  /// (``KeyRowFit/mostKey(_:width:cards:clear:)``).
  var mostKey: CGFloat = .infinity
  /// Whether the pad holds what the person says while they talk (``PadCards/talk``).
  var padTalks = false
  /// Whether the open ground over the row does, on a card that keeps off the picture.
  var groundTalks = false
  /// Where the trackpad stands, or would, in the row's own space, which the card of the Mac's windows covers; nil for
  /// none.
  var pad: CGRect?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var grown = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The most the strip and the panel may take under a fold, which their own room over the row holds shorter still.
  @Environment(\.typingRoom) private var typingRoom
  @Environment(\.dynamicTypeSize) private var typeSize
  // The strip's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0

  var body: some View {
    GeometryReader { room in
      let fold = KeyRowParting.fold(room.reserved(divisionsOnly: true), width: room.size.width)
      row(
        layout(room.size.width, clear: fold),
        width: room.size.width,
        above: room.frame(in: KeyRowLayout.room).minY,
        fold: fold
      )
      // Its cards part and close up as a Duo bends, rather than jump.
      .animation(reduceMotion ? nil : Motion.slide, value: fold)
      .coordinateSpace(KeyRowLayout.rowSpace)
    }
    .frame(height: stacks ? nil : KeyRowFit.height(key: scaled))
    .environment(\.keyFaceScale, KeyRowFit.key(scaled) / KeyRowFit.key(grown))
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.windowCard, value: state.panel == nil && state.windows == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.talk == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: strip == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
  }

  // What the strip takes of the room above the row while it shows, the gap over it included.
  private var stripRoom: CGFloat {
    strip == nil ? .zero : stripHeight + KeyRowLayout.lift
  }

  // Whether the person talks, which leaves the strip out of sight: what it holds has ✕ and ✓ of its own.
  private var talks: Bool {
    state.talk != nil
  }

  // The panel's room over the row and the strip: over a fold right over the row, or with the row far enough under one,
  // what is under it (``KeyRowLayout/panelRoom(_:underFold:crease:)``).
  private func panelRoom(_ above: CGFloat) -> CGFloat {
    KeyRowLayout.panelRoom(
      above - KeyRowLayout.lift - KeyRowLayout.panelMargin - stripRoom,
      underFold: typingRoom - stripRoom,
      crease: overCrease
    )
  }

  // How tall a card on the row is to cover the pad over it, from its own foot over the strip.
  private var padOver: CGFloat {
    max(-(pad?.minY ?? .zero) - KeyRowLayout.lift - stripRoom - overCrease, .zero)
  }

  // What the panel and the tip rise by to clear a fold right over the row, past the lift they have anywhere.
  private var overCrease: CGFloat {
    max(.zero, crease - KeyRowLayout.lift)
  }

  private func layout(_ width: CGFloat, clear fold: ClosedRange<CGFloat>?) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: scaled,
      cards: state.cards,
      stacks: stacks,
      clear: fold
    )
  }

  // A key's height at the person's text size.
  private var scaled: CGFloat {
    min(grown, mostKey)
  }

  // The row's cards, or a talk's keys in their place; the tip, the panel of the Mac's commands or the talk's words, and
  // the strip above it while they show, none taller than the room `above` the row leaves it under the window's bar. Its
  // mode is told as it changes.
  private func row(
    _ layout: KeyRowFit.Layout,
    width: CGFloat,
    above: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> some View {
    let words = state.talk?.size ?? .standard
    let stand = TalkStand(layout, in: width, fold: fold, wordsElsewhere: padTalks || groundTalks, words: words)
    return cards(layout, width: width, fold: fold, stand: stand)
      .modifier(KeyRowDimmedTouch(send: send))
      // Each key fades by its ink: in the row's container of glass the cards' own opacity doesn't show.
      .disabled(!state.isEnabled)
      .overlay(alignment: .top) {
        // On nothing as tall, so they stand above the row whatever their own height, and add none to the row's.
        Color.clear
          .frame(height: .zero)
          .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: KeyRowLayout.lift) {
              over(layout, width: width, above: above, fold: fold, stand: stand)
                .padding(.bottom, overCrease)
                .disabled(!state.isEnabled)
                .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
                // Not the strip, which another takes the place of over the bar: with both half gone it would blink.
                .modifier(KeyRowSwapFade())
              if let strip {
                stands(strip, layout, width: width, above: above, fold: fold)
              }
            }
            .padding(.bottom, KeyRowLayout.lift)
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
      }
      .onChange(of: layout.mode, initial: true) { _, mode in
        send(.laidOut(mode))
      }
  }

  // What stands on the row: the tip; the panel of the Mac's commands or the card of its windows, one drawer whose cards
  // give way to each other in it; or the talk's words.
  @ViewBuilder
  private func over(
    _ layout: KeyRowFit.Layout,
    width: CGFloat,
    above: CGFloat,
    fold: ClosedRange<CGFloat>?,
    stand: TalkStand
  ) -> some View {
    if let tip = state.rowTip {
      NoteCard(note: tip.note, act: { send(tip.action) }, close: { send(.closeTip) })
        .modifier(AcrossRow(span: KeyRowParting.tip(layout, in: width, fold: fold), width: width))
        .transition(AnyTransition(OpacityTransition()))
    }
    if state.panel != nil || state.windows != nil {
      let most = panelRoom(above)
      let hasWindows = state.windows != nil
      let span =
        hasWindows
        ? KeyRowParting.windows(layout, in: width, fold: fold, pad: pad)
        : KeyRowParting.panel(layout, in: width, fold: fold)
      let across = span.upperBound - span.lowerBound
      let sliding = DrawerSliding(keys: .bottom, gap: KeyRowLayout.lift)
      DrawerRoom(height: most, foot: most) {
        ZStack {
          if let windows = state.windows {
            WindowCard(
              state: windows,
              width: across,
              key: scaled,
              least: padOver,
              room: min(most, max(WindowCardLayout.tallest, padOver)),
              send: send
            )
            .modifier(sliding)
            .transition(Motion.cardSwap(still: reduceMotion))
          } else if let panel = state.panel {
            CommandPanelView(
              state: panel,
              width: across,
              key: scaled,
              least: padOver,
              room: most,
              send: send
            )
            .modifier(sliding)
            .transition(Motion.cardSwap(still: reduceMotion))
          }
        }
        .modifier(DrawerCard(keys: .bottom, gap: KeyRowLayout.lift, showsWindows: hasWindows))
        .frame(maxWidth: .infinity, alignment: hasWindows ? .trailing : .center)
        .modifier(AcrossRow(span: span, width: width))
      }
      .transition(KeysDrawer(keys: .bottom, gap: KeyRowLayout.lift, reduceMotion: reduceMotion))
    }
    if let talk = state.talk, !padTalks, !stand.holdsWords {
      let most = groundTalks ? min(panelRoom(above), padOver) : panelRoom(above)
      // As wide as the talk's keys and meter under it.
      TalkTranscript(
        talk: talk,
        look: .card(lines: TalkLayout.lines(in: most + stripRoom, at: typeSize, words: talk.size)),
        send: send
      )
      .modifier(AcrossRow(span: stand.span, width: width))
      // Down over the strip to the talk's own line, the lower of a row's two.
      .padding(.bottom, KeyRowFit.height(key: layout.key) - layout.height - stripRoom)
      .transition(Motion.talkWords)
    }
  }

  // The strip on the row, while it isn't talked over.
  private func stands(
    _ strip: Strip,
    _ layout: KeyRowFit.Layout,
    width: CGFloat,
    above: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> some View {
    // Across the row's cards, edge to edge, where they stand, on one side of a fold.
    let span = KeyRowParting.strip(layout, in: width, fold: fold)
    return
      strip
      .environment(\.typingRoom, min(typingRoom, above - KeyRowLayout.lift - KeyRowLayout.panelMargin))
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        stripHeight = height
      }
      .frame(width: span.upperBound - span.lowerBound)
      .padding(.leading, span.lowerBound)
      // Out of sight and not gone, as the keyboard would go with the field that has it.
      .opacity(talks ? 0 : 1)
      .animation(Motion.givesWay(talks), value: talks)
      .allowsHitTesting(!talks)
      .accessibilityHidden(while: talks)
      .frame(maxWidth: .infinity, alignment: .leading)
      // Only a fade: grown as the panel is, it would hold what leaves it by its top, and its notes would
      // drop over the keys as they fade.
      .transition(Motion.stripComes(said: stripWasSaid))
  }

  // The cards, on one line, parted at a fold through it, or, stacked, on two. The middle's card is as wide as its
  // longer page, the person's keys or the shortcut keys, and More.
  private func cards(
    _ layout: KeyRowFit.Layout,
    width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    stand: TalkStand
  ) -> some View {
    // Within a point, as cells that share a room rarely come to it exactly.
    let atEdge = KeyRowParting.span(layout, in: width, fold: fold).upperBound >= width - 1
    return KeyRowCardsLayout(stacked: layout.stacked, fold: fold) {
      if !layout.left.isEmpty {
        card(layout.left, cell: layout.leftCell, id: .left, stand: stand, atEdge: false)
      }
      if layout.scrolls {
        // Its cells share the room the side cards leave, so the cards take the width exactly.
        KeyRowMiddle(
          layout: layout,
          state: state,
          glass: glass(.middle, stand: stand),
          send: send
        ) {
          fixed(layout)
        }
        .id(layout.middle)
      } else if layout.middleCells > .zero {
        middle(layout, stand: stand)
      }
      if !layout.right.isEmpty {
        card(layout.right, cell: layout.toolCell, id: .right, stand: stand, atEdge: atEdge)
      }
    }
    .overlay(alignment: .topLeading) {
      if let talk = state.talk {
        ForEach(stand.alone, id: \.self) { card in
          let place = stand.pieces[card] ?? .zero
          TalkPiece(card: card, talk: talk, holdsWords: stand.holdsWords, key: side, send: send)
            .frame(width: place.width, height: place.height)
            .modifier(KeyRowSwapFade())
            .background { FullScreenGround() }
            .glassCard(radius: corner)
            .padding(.leading, place.minX)
            .padding(.top, place.minY)
        }
        .transition(.opacity)
      }
    }
  }

  // A card's glass, which a talk's piece takes as the person talks.
  private func glass(_ card: KeyRowGlassID, stand: TalkStand) -> TalkCard<TalkPiece> {
    TalkCard(
      talk: state.talk,
      place: stand.place(card),
      way: stand.way(card),
      radius: corner
    ) { talk in
      TalkPiece(card: card, talk: talk, holdsWords: stand.holdsWords, key: side, send: send)
    }
  }

  private func card(
    _ keys: [KeyRowKey],
    cell: CGFloat,
    id: KeyRowGlassID,
    stand: TalkStand,
    atEdge: Bool
  ) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell)
          .environment(\.keyReach, .of(each, in: keys, atEdge: atEdge))
          .modifier(KeyRowSwapFade(stays: id == .left && each == .palette && each == keys.first))
      }
    }
    .padding(KeyRowLayout.padding)
    .modifier(glass(id, stand: stand))
    .keyRowCard(id)
  }

  // The middle's card where every key fits: the page showing spread over the room of the longer, swapping in place,
  // from the card's start where More stands at its end, else centred; then More.
  private func middle(_ layout: KeyRowFit.Layout, stand: TalkStand) -> some View {
    let alignment: Alignment = layout.fixed.isEmpty ? .center : .leading
    return HStack(spacing: .zero) {
      ZStack(alignment: alignment) {
        page(layout.page(swapped: false), cell: layout.pageCell(swapped: false))
          .offset(x: layout.pageShift(swapped: false))
          .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        page(layout.page(swapped: true), cell: layout.pageCell(swapped: true))
          .offset(x: layout.pageShift(swapped: true))
          .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
      }
      .frame(width: CGFloat(layout.slots) * layout.cell, alignment: alignment)
      fixed(layout)
    }
    .padding(KeyRowLayout.padding)
    .modifier(KeyRowSwapFade())
    .modifier(glass(.middle, stand: stand))
    .keyRowCard(.middle)
  }

  // The keys fixed at the middle card's end: More.
  private func fixed(_ layout: KeyRowFit.Layout) -> some View {
    ForEach(layout.fixed, id: \.self) { each in
      key(each, width: layout.cell)
    }
  }

  // A page of the middle's keys.
  private func page(_ keys: [KeyRowKey], cell: CGFloat) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell)
      }
    }
  }

  // A key on a card.
  private func key(_ key: KeyRowKey, width: CGFloat) -> some View {
    KeyRowFixedKey(
      state: state,
      key: key,
      width: width,
      height: side,
      send: send
    )
  }

  private var side: CGFloat {
    KeyRowFit.key(scaled)
  }

  // The glass's corner: a capsule's, at the row's height.
  private var corner: CGFloat {
    KeyRowFit.height(key: scaled) / 2
  }
}

extension KeyRow where Strip == EmptyView {
  /// A row with no strip over it.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  init(state: KeyRowState, send: @escaping (KeyRowEvent) -> Void) {
    self.init(state: state, send: send, strip: nil)
  }
}

#if DEBUG
  #Preview("At a wide window's width, an upright iPad's, and a phone's") {
    VStack(spacing: Spacing.l) {
      ForEach([1357, 728, 377], id: \.self) { width in
        KeyRow(state: PreviewStates.keyRow) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }

  #Preview("At an iPhone 18 Pro's width and an iPhone SE's") {
    VStack(spacing: Spacing.l) {
      ForEach([386, 359], id: \.self) { width in
        KeyRow(state: PreviewStates.keyRow) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }

  #Preview("At a phone's width without and with a hardware keyboard, at the default and the largest text") {
    VStack(spacing: Spacing.l) {
      ForEach([DynamicTypeSize.large, .accessibility5], id: \.self) { size in
        ForEach([PreviewStates.keyRow, PreviewStates.keyRowHardware], id: \.right) { row in
          KeyRow(state: row) { _ in }
            .frame(width: 386)
        }
        .dynamicTypeSize(size)
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }

  #Preview("While the person talks to type, at a phone's width and an iPad's, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([PreviewStates.phoneWidth, 728], id: \.self) { width in
          KeyRow(state: PreviewStates.keyRow(talking: PreviewStates.talkWords)) { _ in }
            .frame(width: width)
            .padding(.top, TalkLayout.height(lines: TalkLayout.cardLines, at: .large))
        }
      }
      .environment(PreviewStates.talkBeat)
      .sampleOver(PreviewStates.wallpaper)
    }
  }

  #Preview("A modifier once and one locked, the shortcut keys swapped in, and paused, dark") {
    VStack(spacing: Spacing.xxl) {
      ForEach(PreviewStates.keyRows, id: \.name) { sample in
        KeyRow(state: sample.state) { _ in }
          .frame(width: 377)
      }
    }
    .sampleOver(PreviewStates.wallpaper)
    .preferredColorScheme(.dark)
  }
#endif
