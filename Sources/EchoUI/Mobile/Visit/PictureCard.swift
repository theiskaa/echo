import SwiftUI

/// The Mac's picture as a card on the page's ground: in the shown display's shape, as large as fits the room it is
/// given, at its top where a deck stands under it and else with the keys row as one block in the room's middle
/// (``PictureRoom``), and over it what the Mac's window draws over its picture (``ViewerOverlay``) but the control
/// ring, kept inside the picture's corner. The card's face, edge and shadow (``StageCardLook``) and the control ring
/// are the stage's, drawn round what it shows of the picture, so they follow a zoom as it moves; none is drawn here.
/// Until the display's shape is known the picture has the whole room. It is fitted again whenever its room changes. The
/// picture rounds its own corner (``MainLayout/screenRadius``), so nothing here masks the layer it is drawn into. The
/// control note shows as the state says, and the control hint plays at the picture's foot. It stands clear of the keys
/// row while that shows (``PictureRoom``), so the row covers none of it. While a keyboard covers the room's foot, the
/// card rises as the state says, its top going under the bar, whose ground shows then; the notes and the line stand
/// above what covers its foot. While the room is a trackpad, the room under the picture is drawn as the pad
/// (``DeckRule``, ``TrackpadSurface``), as wide as the picture and with its corner, and ends above what a keyboard
/// brings to the room's foot; beside the rail, and held sideways with no room for one, the picture itself is the pad
/// (``PicturePad``), its corner at its outer foot. A trackpad room past Fit keeps its pad, shrinking as the picture
/// grows over it, with the fingers as they pinch (``PadRoom``, ``PadStand``). The trackpad's lesson stands on the pad
/// where it has room, else in a card over the picture's foot (``TrackpadLessonLayout``), and each step passed is felt.
/// While the drag lock holds the Mac's button with no finger, the pad says so at its top (``PadNote``). The pad stands
/// while the person watches too, where it will once they control, so taking control or giving it back moves nothing:
/// watching, it takes no finger and says so in its middle (``WatchedPad``), which fades as control begins, with Take
/// Control under it in the keys row's place (``WatchingBar``). A zoom while watching moves only the picture. Watching
/// and controlling switch as one springy move, felt once for each switch the person makes. The stats stand at the pad's
/// top too (``PadStatsView``), so they cover none of the picture they measure, whole while the person watches and their
/// numbers alone while they control, which make way for the lock's words on a pad too low for both; where no pad has
/// room for them, on the picture. What the visit says has one place too, a card under them (``NoteCard``): the tips
/// about the keys, why Echo took control and the visit's other notes; where the pad has no room for it (``PadCards``),
/// the tips stand on the page's ground (``GroundCards``) or over the keys row and the rest on the picture, as on a Mac.
/// While the link is tried again the picture fades into the page and the pad says which Mac is looked for
/// (``PadSearch``), in the place of what else its middle says; where it has no room for that, the picture darkens under
/// Reconnecting's chip, as on a Mac. The files card stands at the pad's top, right under the stats and a note while
/// they show, and where the note left it once the person puts that away (``KeptRoom``), solid and as wide as they are,
/// so it covers none of the picture; where no pad has room for it (``CornerCardLayout/onPad(_:taken:lesson:at:)``), the
/// page draws it on its own ground (``GroundCardPlace``); and where neither has, at the picture's foot, as on a Mac
/// (``CornerCardCorner``) but solid, in the corner the pad's leaves free and in the room the stats and the pad's corner
/// leave it (``CornerCardPlacement``), its words shorter where they don't fit there, with the notes, the line, the
/// stats on its side and the lesson's card risen over it. Beside the rail, where no bar holds the Mac's sound, the
/// speaker stands at the picture's top right (``SoundButton``), taking its own press. iOS's own, as the Mac's window
/// places its picture with an AppKit pane inside the window's card; the rule that fits it and what is over it are the
/// Mac's.
struct PictureCard<Picture: View>: View {
  /// The picture's shape and what is over it; nil while no visit is under way.
  let state: MobilePictureState?
  /// The picture's room as the window tells it, which says where the picture stands in it (``PictureRoom``).
  var room = PictureRoom(whole: .zero)
  /// Whether the picture stands beside the rail (``StageStand``): the rail holds Take Control while watching, and in
  /// Trackpad mode the picture is the pad, its corner on its outer edge.
  var besideRail = false
  /// Where Take Control, and the pad while the person watches, stand (``KeySlotRule``): the one answer the keys row's
  /// place and the rail take too, so the pad holds Take Control only where neither does; nil for a card alone.
  var slot: KeySlot?
  /// What the notes and cards over a picture in full screen keep clear of; the picture itself keeps clear of nothing.
  var clear = EdgeInsets()
  /// How far in from the glass's edges what stands in the middle of a picture in full screen keeps, clear of the sides.
  var betweenSides: CGFloat = 0
  /// How far in from the picture's trailing side the stats on it keep (``VisitLayout/statsInset``).
  var statsInset: CGFloat = 0
  /// Where full screen's trailing side stands on the glass, out or away, which the stats move in past where they reach
  /// it; nil where nothing stands there.
  var statsAside: StatsAside?
  /// Whether that side is out.
  var sideIsOut = false
  /// Whether the files card stands on the page's ground round the picture (``GroundCardPlace``), where the page draws
  /// it, rather than here.
  var filesOnGround = false
  /// How much of the picture's foot the tip over the keys row covers (``VisitLayout/tipCover``), which what stands
  /// there rises over, as over a keyboard.
  var tipCover: CGFloat = .zero
  /// Skips the rest of the trackpad's lesson.
  var skipLesson: () -> Void = {}
  /// Starts controlling the Mac, as Take Control on the pad asks.
  var take: () -> Void = {}
  /// Plays the Mac's sound here (true), or mutes it (false), as the speaker on the picture offers.
  var wantSound: (Bool) -> Void = { _ in }
  /// Has the picture fill the glass.
  var fillGlass: () -> Void = {}
  /// Does what the files card's action names: Bring for what the Mac copied, Share… for files saved here,
  /// Send Again for files that failed.
  var act: () -> Void = {}
  /// The tip about the keys, which the pad says where it holds the visit's notes (``PadCards``).
  var tip: KeyRowTip?
  /// What the person says as they talk to type, which the pad says where it has the room (``PadCards``); nil while they
  /// don't.
  var talk: TalkState?
  /// Whether the tip's button can do what it says: while input goes to the Mac.
  var tipActs = true
  /// Does what the tip's button or its ✕ asks.
  var answerTip: (KeyRowEvent) -> Void = { _ in }
  /// Cancels the files going or coming, or puts away what waits for Bring or to be sent again, as the files card's ✕
  /// asks.
  var cancelTransfer: () -> Void = {}
  /// Told whether the files card's place on the picture is at its top rather than its foot, whether or not one shows.
  var filesAtTop: (Bool) -> Void = { _ in }
  @ViewBuilder let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The files card's height as it last showed, which the notes over it rise above and the pad's stand under.
  @State private var cardHeight: CGFloat = .zero
  // The stats card's height on the pad as it last showed, which what else the pad holds stands under.
  @State private var padStatsHeight: CGFloat = .zero
  // The note card's height on the pad as it last showed.
  @State private var noteHeight: CGFloat = .zero
  // The room the files card on the pad keeps of a note the person put away from over it.
  @State private var kept = KeptRoom()
  // Where the stats stand on the picture, while they show, which the files card stands clear of.
  @State private var statsFrame: CGRect?
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    GeometryReader { room in
      laidOut(
        PictureCardLayout(
          size: room.size,
          room: self.room,
          besideRail: besideRail,
          watched: slot?.watchedPad,
          state: state,
          tip: tip,
          talk: talk,
          at: typeSize
        )
      )
    }
    // Watching and controlling switch as one move: the trackpad that comes or goes under the picture, the bar's words
    // and the control ring all on one spring, which takes over from wherever the last switch stood.
    .modifier(ModeSwitchMotion(value: state?.chrome.chosen))
  }

  // The card and what stands on its pad, where the layout has them.
  private func laidOut(_ layout: PictureCardLayout) -> some View {
    card(layout)
      .overlay(alignment: .topLeading) {
        if !besideRail {
          let frame = lifted(layout.picture)
          fullScreenButton
            .padding(ViewerLayout.soundInset)
            .modifier(
              PictureCorner(
                corner: CGPoint(x: frame.maxX, y: min(shown(frame).maxY, frame.maxY - buttonFoot(layout))),
                cover: buttonCover(layout, on: frame)
              )
            )
            // It rises over the files card as the notes do (``ViewerOverlay``).
            .animation(Motion.strong(Motion.crossFade), value: cardTop(layout) == nil)
            .animation(Motion.strong(Motion.crossFade), value: tipCover)
        }
      }
      .onChange(of: placement(layout).atTop, initial: true) { _, atTop in
        filesAtTop(atTop)
      }
      .onChange(of: layout.note) { _, note in
        kept.follow(note: note, files: layout.held.keepsNote)
      }
      .onChange(of: layout.held.keepsNote) { _, keeps in
        kept.follow(note: layout.note, files: keeps)
      }
      .background(alignment: .topLeading) {
        if let pad = layout.pad {
          onPad(pad, in: layout.size) {
            TrackpadSurface(places: layout.searches || layout.talk != nil ? nil : padPlaces)
          }
          .transition(.opacity)
        }
      }
      .overlay(alignment: .topLeading) {
        if let pad = layout.pad {
          onPad(pad, in: layout.size) {
            cards(layout, across: pad.width)
          }
          .transition(.opacity)
        }
      }
      .overlay(alignment: .topLeading) {
        if let pad = layout.pad {
          onPad(pad, in: layout.size) {
            middle(layout)
          }
          .transition(.opacity)
        }
      }
      .overlay(alignment: .topLeading) {
        if let lesson = state?.lesson {
          lessonView(
            lesson,
            place: TrackpadLessonLayout.place(pad: layout.deck),
            picture: shown(lifted(layout.picture)),
            room: layout.size,
            foot: hintFoot(layout)
          )
          .transition(lessonFade)
        }
      }
      .overlay(alignment: .topLeading) {
        mark(shows: padNote != nil) {
          if let note = padNote, let pad = layout.deck ?? (layout.padOnPicture ? lifted(layout.picture) : nil) {
            atTop(PadNote(words: note, onPicture: layout.deck == nil), of: pad, under: cardsHeight(layout))
              .transition(.opacity)
          }
        }
      }
      .overlay(alignment: .topLeading) {
        mark(shows: padPlaces != nil) {
          if layout.padOnPicture, let places = padPlaces {
            let whole = CGRect(origin: .zero, size: room.card(layout.size).screen)
            let pad = room.overStrip(state?.restsZoomed == true ? whole : lifted(layout.picture))
            PadPlacesView(state: places)
              .frame(width: pad.width, height: pad.height)
              .offset(x: pad.minX, y: pad.minY)
              .transition(.opacity)
          }
        }
      }
  }

  // A mark on the pad, which fades as it comes and goes: with the switch between watching and controlling, or on its
  // own as the link drops and returns or the lock takes and drops a drag.
  private func mark(shows: Bool, @ViewBuilder _ content: () -> some View) -> some View {
    ZStack(alignment: .topLeading, content: content)
      .transaction(value: shows) { change in
        change.animation = change.animation ?? Motion.strong(Motion.crossFade)
      }
  }

  // The pad's own note at its top, under the cards there, making way as one comes or goes.
  private func atTop(_ note: PadNote, of pad: CGRect, under cards: CGFloat?) -> some View {
    let top = CornerCardLayout.padNoteTop(cards: cards)
    return
      note
      .padding(.top, top)
      .animation(Motion.strong(Motion.crossFade), value: top)
      .frame(width: pad.width, height: pad.height, alignment: .top)
      .offset(x: pad.minX, y: pad.minY)
  }

  // What the pad says in its middle: what the person says as they talk to type, in all its room under the cards; which
  // Mac is looked for; or that it is the trackpad while the person watches. It goes by the pad's height as it shows,
  // which a pinch changes.
  private func middle(_ layout: PictureCardLayout) -> some View {
    let cards = cardsHeight(layout)
    return GeometryReader { pad in
      ZStack {
        if let talk = layout.talk {
          TalkTranscript(talk: talk, look: .pad)
            .padding(.top, cards.map { CornerCardLayout.padNoteTop(cards: $0) } ?? .zero)
            .transition(Motion.talkWords)
        } else if layout.searches, let search = state?.search {
          inMiddle(PadSearch(state: search), of: pad.size.height, under: cards, least: PadSearchLayout.leastPad)
        } else if let watching = state?.watching {
          let top = CornerCardLayout.padMiddleTop(cards: cards, pad: pad.size.height, least: watchedRoom)
          let take = slot?.take == .deck ? take : nil
          let watched = WatchedPad(bar: watching, room: pad.size.height - top, take: take)
          inMiddle(watched, of: pad.size.height, under: cards, least: watchedRoom)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .animation(Motion.strong(Motion.crossFade), value: state?.search == nil)
    .animation(Motion.strong(Motion.crossFade), value: layout.talk == nil)
  }

  // Words in the pad's middle, clear of its cards by the room they need themselves, so those that go fade where they
  // stood.
  private func inMiddle(_ words: some View, of pad: CGFloat, under cards: CGFloat?, least: CGFloat) -> some View {
    let top = CornerCardLayout.padMiddleTop(cards: cards, pad: pad, least: least)
    return
      words
      .padding(.top, top)
      .animation(Motion.strong(Motion.crossFade), value: top)
      .transition(.opacity)
  }

  // The room the pad's words take while the person watches, with Take Control over them where it stands there.
  private var watchedRoom: CGFloat {
    PadStatsLayout.below(watching: state?.watching != nil, take: slot?.take == .deck)
  }

  // What stands on the pad under the picture, moving with it as a pinch does.
  private func onPad<Content: View>(
    _ pad: CGRect,
    in room: CGSize,
    @ViewBuilder content: () -> Content
  ) -> some View {
    PadStand(
      deck: pad,
      room: room,
      display: state?.pinchShape,
      cover: cover,
      halves: self.room.card(room).halves,
      content: content
    )
  }

  // The cards at the pad's top: the stats, under them what the visit says, and the files card where it fits so, which
  // fade as they come and go. The files card has the room the others leave, and under it and the stats the pad's own
  // words and Take Control keep theirs; a note without the stats keeps its words whole instead, on a pad with room for
  // both. A note the person put away leaves the files card its room, empty (``KeptRoom``). A pinch that leaves the pad
  // less than the cards need cuts them at its edge.
  private func cards(_ layout: PictureCardLayout, across width: CGFloat) -> some View {
    VStack(alignment: .trailing, spacing: CornerCardLayout.noteGap) {
      if let stats = layout.stats {
        PadStatsView(state: stats, brief: state?.chrome.chosen == .controlling)
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            padStatsHeight = height
          }
          .layoutPriority(1)
          .transition(.opacity)
      }
      if let note = layout.note {
        noteCard(note)
      } else if let over = over(layout) {
        Color.clear
          .frame(height: over)
      }
      if layout.held.files {
        files(atTop: true, fit: CornerCardLayout.fit(width: width, at: typeSize), face: .solid)
          .frame(maxWidth: NoteCardLayout.width)
      }
    }
    .padding(.bottom, layout.stats == nil && (layout.note != nil || over(layout) != nil) ? .zero : watchedRoom)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    .padding(CornerCardLayout.padInset)
    .clipped()
    .animation(Motion.strong(Motion.crossFade), value: layout.stats == nil)
    .animation(Motion.strong(Motion.crossFade), value: layout.note)
    .animation(Motion.strong(Motion.crossFade), value: over(layout))
  }

  // The room the files card on the pad keeps of a note put away; nil for none.
  private func over(_ layout: PictureCardLayout) -> CGFloat? {
    kept.over(note: layout.note, files: layout.held.keepsNote)
  }

  // How tall the cards at the pad's top stand together, as they last showed; nil with none.
  private func cardsHeight(_ layout: PictureCardLayout) -> CGFloat? {
    PadStatsLayout.cards(
      layout.stats == nil ? nil : padStatsHeight,
      layout.note == nil ? over(layout) : noteHeight,
      layout.files ? cardHeight : nil
    )
  }

  // One note fades into the next in its place.
  private func noteCard(_ note: NoteCardState) -> some View {
    ZStack(alignment: .topTrailing) {
      NoteCard(
        note: note,
        canAct: tipActs,
        act: {
          kept.putAway(noteHeight)
          tip.map { answerTip($0.action) }
        },
        close: {
          kept.putAway(noteHeight)
          answerTip(.closeTip)
        }
      )
      .id(note)
      .transition(.opacity)
    }
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.height
    } action: { height in
      noteHeight = height
    }
    .layoutPriority(1)
    .transition(.opacity)
  }

  // The files card in a corner of the room it is given, which it tells its height.
  private func files(
    side: HorizontalEdge = .trailing,
    atTop: Bool,
    fit: CornerCardFit,
    face: CornerCardFace,
    isAside: Bool = false
  ) -> some View {
    CornerCardCorner(
      state: isAside ? nil : state?.chrome.transfer,
      side: side,
      atTop: atTop,
      fit: fit,
      face: face,
      primary: act,
      cancel: cancelTransfer
    ) {
      cardHeight = $0
    }
  }

  // Whether the files card stands off the picture, on the pad or the page's ground.
  private func filesAway(_ held: PadCards) -> Bool {
    held.files || filesOnGround
  }

  // Whether what the person says stands over the picture, on a card of its own, which the files card there makes way
  // for until the talk is done.
  private func talksOver(_ held: PadCards) -> Bool {
    talk != nil && !held.talk
  }

  // What is drawn over the picture: the visit's, its files card left out while that stands off the picture or at its
  // top, so no note rises over a card that isn't under it, and its stats and its note while they stand off it.
  private func overPicture(_ chrome: ViewerChromeState, held: PadCards, filesAtTop: Bool) -> ViewerChromeState {
    var over = chrome
    if filesAway(held) || talksOver(held) || filesAtTop {
      over.transfer = nil
    }
    if held.search {
      over.dimmed = false
      over.reconnecting = nil
    }
    if held.stats {
      over.statsLines = []
    }
    if held.notes, !chrome.dropping {
      over.note = nil
    }
    return over
  }

  // The trackpad's lesson: on the pad where it has room, else in a card over the foot of the picture as it shows, risen
  // clear of what covers the room's foot, and as wide as its words need where the picture shows narrower.
  @ViewBuilder
  private func lessonView(
    _ lesson: TrackpadLessonState,
    place: TrackpadLessonLayout.Place,
    picture: CGRect,
    room: CGSize,
    foot: CGFloat
  ) -> some View {
    switch place {
    case .pad(let pad):
      TrackpadLessonView(lesson: lesson, look: .pad, skip: skipLesson)
        .frame(width: pad.width, height: pad.height)
        .offset(x: pad.minX, y: pad.minY)
    case .card:
      let card = TrackpadLessonLayout.card(picture: picture, in: room, foot: foot + footCover)
      TrackpadLessonView(lesson: lesson, look: .card, skip: skipLesson)
        .modifier(PastFold())
        .frame(width: card.width, height: card.height, alignment: .bottom)
        .offset(x: card.minX, y: card.minY)
    }
  }

  // What shows of the picture in its frame: zoomed past Fit, only as tall as the stage shows it, from the frame's top.
  private func shown(_ frame: CGRect) -> CGRect {
    guard let height = state?.shownHeight, height < frame.height else {
      return frame
    }
    return CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: height)
  }

  // How much of the card's top has risen out of the room, under the bar: what stands at its top stands below that.
  private func coveredTop(_ frame: CGRect) -> CGFloat {
    max(clear.top, lift - frame.minY)
  }

  // Whether the stats make way for full screen's side: while it is out, and with Reduce Motion while it is away too, so
  // they never move for it.
  private var makesWay: Bool {
    sideIsOut || reduceMotion
  }

  // How far above the picture's foot the way into full screen stands: over what covers it, and over the files card in
  // its corner.
  private func buttonFoot(_ layout: PictureCardLayout) -> CGFloat {
    let placed = placement(layout)
    guard placed.side == .trailing, let top = cardTop(layout) else {
      return footCover
    }
    return footCover + top
  }

  // The top of what the way into full screen stays over as the picture grows under it, down the room: a keyboard, and
  // what stands on the picture's foot, which stays where that is at rest however much room is under it.
  private func buttonCover(_ layout: PictureCardLayout, on frame: CGRect) -> CGFloat {
    let foot = buttonFoot(layout)
    return min(cover ?? layout.size.height, foot > .zero ? frame.maxY - foot : layout.size.height)
  }

  // The picture's frame as it stands now, risen clear of a keyboard.
  private func lifted(_ frame: CGRect) -> CGRect {
    frame.offsetBy(dx: .zero, dy: -lift)
  }

  // The card at the picture's frame, and over its ground the picture's own view, which spans the whole room and is
  // told where the picture stands in it, so what fingers do in the room around the picture reaches it.
  private func card(_ layout: PictureCardLayout) -> some View {
    let frame = layout.picture
    return
      Color.clear
      .frame(width: frame.width, height: frame.height)
      .overlay(alignment: .topLeading) {
        picture
          .frame(width: layout.size.width, height: layout.size.height)
          .offset(x: -frame.minX, y: lift - frame.minY)
          .environment(\.pictureFrame, lifted(frame))
      }
      .overlay {
        pausedFade(layout.held.search && state?.chrome.dimmed == true)
      }
      .overlay {
        if let state {
          ViewerOverlay(
            state: overPicture(
              state.chrome,
              held: layout.held,
              filesAtTop: placement(layout).atTop
            ),
            showsControlNote: state.showsControlNote && !layout.held.notes,
            corner: corner,
            footInset: footCover,
            headInset: coveredTop(frame),
            trailingInset: statsInset,
            statsAside: makesWay ? statsAside?.from(frame.minY - lift) : nil,
            sideInset: betweenSides,
            drawsRing: false,
            cardTop: cardTop(layout)
          ) {
            statsFrame = $0
          }
          // With the side that comes or goes, on its curve.
          .transaction(value: makesWay) {
            $0.animation = $0.animation ?? (makesWay ? Motion.sideIn : Motion.sideOut)
          }
          .clipShape(shape)
        }
      }
      .overlay(alignment: .topTrailing) {
        // Beside the rail the picture's foot is the pad's corner's, so the way into full screen stands up here too.
        // As far apart as their touches reach past them, so the two never overlap.
        HStack(spacing: Spacing.m) {
          if besideRail {
            fullScreenButton
          }
          if let speaker {
            SoundButton(state: speaker, press: wantSound)
              .transition(.opacity)
          }
        }
        .animation(Motion.strong(Motion.crossFade), value: speaker == nil)
        .padding(ViewerLayout.soundInset)
        // A card risen clear of a keyboard has its top cut off: they stay where they can be seen.
        .padding(.top, coveredTop(frame))
        .opacity(coversButtons(frame) ? 0 : 1)
        .allowsHitTesting(!coversButtons(frame))
        .accessibilityHidden(while: coversButtons(frame))
        .animation(Motion.strong(Motion.crossFade), value: coversButtons(frame))
      }
      .overlay(alignment: cardCorner(placement(layout))) {
        if !filesAway(layout.held) {
          let placed = placement(layout)
          files(
            side: placed.side,
            atTop: placed.atTop,
            fit: placed.fit(at: typeSize),
            face: .card,
            isAside: talksOver(layout.held)
          )
          .frame(width: placed.room.width, height: placed.room.height)
          .padding(CornerCardLayout.inset)
          .padding(.horizontal, betweenSides)
          .padding(placed.atTop ? .top : .bottom, placed.atTop ? coveredTop(frame) : footCover + placed.raise)
          .animation(Motion.strong(Motion.crossFade), value: tipCover)
        }
      }
      .overlay(alignment: .bottom) {
        if state?.lesson == nil, let hint = state?.hint {
          ControlHint.played(hint)
            // Clear of the way into full screen, where that stands at the foot too.
            .padding(.horizontal, besideRail ? CornerCardLayout.inset : ViewerLayout.soundReach)
            .modifier(PastFold())
            .padding(.bottom, hintFoot(layout) + footCover)
        }
      }
      .position(x: frame.midX, y: frame.midY - lift)
  }

  // The way into full screen, while the picture isn't.
  @ViewBuilder private var fullScreenButton: some View {
    if let chrome = state?.chrome, !room.fills {
      FullScreenButton(name: chrome.fullScreen, symbol: chrome.fullScreenSymbol, press: fillGlass)
        .transition(.opacity)
    }
  }

  // What a paused picture fades under while the pad says why.
  private func pausedFade(_ fades: Bool) -> some View {
    ZStack {
      if fades {
        Colors.pausedFade
          .transition(.opacity)
      }
    }
    .clipShape(shape)
    .allowsHitTesting(false)
    .animation(Motion.strong(Motion.crossFade), value: fades)
  }

  // Where the files card stands on the picture, and the room it has there, clear of the pad's corner where the picture
  // is the pad, and between full screen's sides.
  private func placement(_ layout: PictureCardLayout) -> CornerCardPlacement {
    CornerCardPlacement.place(
      picture: CGSize(width: layout.picture.width - betweenSides * 2, height: layout.picture.height),
      foot: footCover,
      head: coveredTop(layout.picture),
      padOnPicture: layout.padOnPicture,
      leftHanded: state?.padPlaces.leftHanded ?? false,
      padCorner: padPlaces != nil,
      speaker: speaker != nil,
      stats: state?.chrome.statsLines.isEmpty == false ? statsFrame?.offsetBy(dx: -betweenSides, dy: .zero) : nil
    )
  }

  // The corner of the picture the files card stands in.
  private func cardCorner(_ placed: CornerCardPlacement) -> Alignment {
    switch (placed.side, placed.atTop) {
    case (.leading, false): .bottomLeading
    case (.trailing, false): .bottomTrailing
    case (.leading, true): .topLeading
    case (.trailing, true): .topTrailing
    }
  }

  // How far above the foot of the picture the files card's top stands, while it shows at the foot and once it is
  // measured.
  private func cardTop(_ layout: PictureCardLayout) -> CGFloat? {
    let placed = placement(layout)
    guard state?.chrome.transfer != nil, !filesAway(layout.held), !talksOver(layout.held),
      cardHeight > .zero, !placed.atTop
    else {
      return nil
    }
    return CornerCardLayout.inset + placed.raise + cardHeight
  }

  // How far above what covers the foot of the picture the line and the lesson's card stand: over the files card while
  // it shows there.
  private func hintFoot(_ layout: PictureCardLayout) -> CGFloat {
    guard let top = cardTop(layout) else {
      return MainLayout.hintBottom
    }
    return CornerCardLayout.overCard(top: top)
  }

  // The trackpad's lesson fades as it comes and goes, on an animation of its own, as nothing else animates the state
  // that shows it: Skip would put it away at once.
  private var lessonFade: some Transition {
    OpacityTransition()
      .animation(Motion.strong(Motion.crossFade))
  }

  // What the pad says while the drag lock holds its button, on the trackpad the person controls with, its lesson not on
  // it.
  private var padNote: String? {
    guard let state, state.marksPad else {
      return nil
    }
    return state.padNote
  }

  // The pad's corner while it is the trackpad the person controls with and its lesson isn't on it.
  private var padPlaces: PadPlacesState? {
    guard let state, state.marksPad, !room.fills else {
      return nil
    }
    return state.padPlaces
  }

  // The Mac's sound, where the speaker for it stands on the picture: beside the rail, as no bar is there to mark it.
  private var speaker: SoundButtonState? {
    besideRail && !room.fills ? state?.chrome.sound : nil
  }

  private var lift: CGFloat {
    state?.lift ?? .zero
  }

  // The top of what stands on a keyboard at the room's foot, as a height in the room; nil while no keyboard is up.
  private var cover: CGFloat? {
    room.cover
  }

  // Whether what stands on Echo's keyboard reaches up to the buttons at the picture's top, which are out of sight then.
  private func coversButtons(_ frame: CGRect) -> Bool {
    let foot = frame.minY - lift + coveredTop(frame) + ViewerLayout.soundFoot
    return room.cover.map { $0 < foot } ?? false
  }

  private var footCover: CGFloat {
    max(state?.footCover ?? .zero, clear.bottom, tipCover)
  }

  // Square where the picture fills the glass, whose own corners cut it.
  private var corner: CGFloat {
    room.fills ? .zero : MainLayout.screenRadius
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: corner, style: .continuous)
  }
}

#if DEBUG
  #Preview("A wide display, an upright one, and one whose shape isn't known yet") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.mobilePictures, id: \.name) { sample in
        PictureCard(state: sample.state) {
          PreviewStates.mobileStandIn(for: sample.state)
        }
        .frame(width: 320, height: 240)
      }
    }
    .sampleOver(Colors.page)
  }

  #Preview("The files card on the pad under an upright phone's picture, light and dark") {
    LightAndDark {
      PictureCard(state: PreviewStates.mobileFilesOnPad) {
        PreviewStates.mobileStandIn(for: PreviewStates.mobileFilesOnPad)
      }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      .padding()
      .background(Colors.page)
    }
  }

  #Preview("The files card at the picture's foot: sending, Bring, copied, failed; light and dark") {
    LightAndDark(spacing: Spacing.l) {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileFilesCards, id: \.name) { sample in
          PictureCard(state: sample.state) {
            PreviewStates.mobileStandIn(for: sample.state)
          }
          .frame(width: 360, height: 260)
        }
      }
    }
    .sampleOver(Colors.page)
  }

  #Preview("Beside the rail, the files card in the bottom left corner") {
    PictureCard(state: PreviewStates.mobileFilesCards[1].state, besideRail: true) {
      PreviewStates.mobileStandIn(for: PreviewStates.mobileFilesCards[1].state)
    }
    .frame(width: 640, height: 360)
    .sampleOver(Colors.page)
  }

  #Preview("Paused, dark") {
    PictureCard(state: PreviewStates.mobilePaused) {
      PreviewStates.mobileStandIn(for: PreviewStates.mobilePaused)
    }
    .frame(width: 640, height: 480)
    .sampleOver(Colors.page)
    .preferredColorScheme(.dark)
  }
#endif
