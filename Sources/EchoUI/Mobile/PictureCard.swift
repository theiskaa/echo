import SwiftUI

/// The Mac's picture as a card on the page's ground: in the shown display's shape, as large as fits the room it is
/// given, at its top where a deck stands under it and else with the keys row as one block in the room's middle
/// (``PictureRoom``), and over it what the Mac's window draws over its picture (``ViewerOverlay``) but the control
/// ring, kept inside the picture's corner. The card's face, edge and shadow (``StageCardLook``) and the control ring
/// are the stage's, drawn round what it shows of the picture, so they follow a zoom as it moves; none is drawn here.
/// Until the display's shape is known the picture has the whole room. It is fitted again whenever its room changes. The
/// picture rounds its own corner (``MainLayout/screenRadius``), so nothing here masks the layer it is drawn into. The
/// control note shows as the state says, and the control hint plays at the picture's foot. Its room ends above the keys
/// row while that shows (``PictureRoom``), so the row covers none of it. While a keyboard covers the room's foot, the
/// card rises as the state says, its top going under the bar, whose ground shows then; the notes and the line stand
/// above what covers its foot. While the room is a trackpad, the room under the picture is drawn as the pad
/// (``DeckRule``, ``TrackpadSurface``), as wide as the picture and with its corner, which dips under a tap that clicks
/// and ends above what a keyboard brings to the room's foot. A trackpad room past Fit keeps its pad, shrinking as the
/// picture grows over it, with the fingers as they pinch (``PadRoom``, ``PadStand``). The trackpad's lesson stands on
/// the pad where it has room, else in a card over the picture's foot (``TrackpadLessonLayout``), and each step passed
/// is felt. While the drag lock holds the Mac's button with no finger, the pad says so at its top (``PadNote``). The
/// pad stands while the person watches too, where it will once they control, so taking control or giving it back moves
/// nothing: watching, it takes no finger and holds Take Control in its middle (``DeckTakeControl``), which fades as
/// control begins; where no pad stands, Take Control is in the keys row's place (``WatchingBar``). A zoom while
/// watching moves only the picture. Watching and controlling switch as one springy move, felt once for each switch the
/// person makes. The speaker stands at the picture's top right (``SoundButton``), taking its own press. The Mac's files
/// card stands at the picture's foot, as on a Mac (``CornerCardCorner``), in the corner the pad's leaves free and in
/// the room the speaker, the stats and the pad's corner leave it (``CornerCardPlacement``), its words shorter where
/// they don't fit there, with the notes, the line, the stats on its side and the lesson's card risen over it. iOS's
/// own, as
/// the Mac's window places its picture with an AppKit pane inside the window's card; the rule that fits it and what is
/// over it are the Mac's.
struct PictureCard<Picture: View>: View {
  /// The picture's shape and what is over it; nil while no visit is under way.
  let state: MobilePictureState?
  /// The picture's room as the window tells it, which says where the picture stands in it (``PictureRoom``).
  var room = PictureRoom(whole: .zero)
  /// Whether the picture fits its room, which then ends above the keys row.
  var fits = true
  /// Whether the picture stands beside the rail (``StageStand``): the rail holds Take Control while watching, and in
  /// Trackpad mode the picture is the pad, its corner on its outer edge.
  var besideRail = false
  /// While the person watches, whether Take Control stands on the pad under the picture: the one answer the keys row's
  /// place takes too, which shows the watching bar only where this is false (``DeckRule/drawn(_:picture:in:takes:)``).
  var deckTakes = false
  /// Skips the rest of the trackpad's lesson.
  var skipLesson: () -> Void = {}
  /// Starts controlling the Mac, as Take Control on the pad asks.
  var take: () -> Void = {}
  /// Plays the Mac's sound here (true), or mutes it (false), as the speaker at the picture's top right offers.
  var wantSound: (Bool) -> Void = { _ in }
  /// Does what the files card's action names: Bring for what the Mac copied, Share… for files saved here.
  var act: () -> Void = {}
  /// Cancels the files going or coming, or puts away what waits for Bring, as the files card's ✕ asks.
  var cancelTransfer: () -> Void = {}
  @ViewBuilder let picture: Picture
  // The files card's height as it last showed, which the notes over it rise above.
  @State private var cardHeight: CGFloat = .zero
  // Where the stats stand on the picture, while they show, which the files card stands clear of.
  @State private var statsFrame: CGRect?
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    GeometryReader { room in
      let split = zoomedSplit(in: room.size)
      let frame = split?.picture ?? fitted(in: room.size)
      let stands = split == nil ? DeckRule.frame(in: room.size, picture: lifted(frame), cover: cover) : split?.pad
      let deck = DeckRule.drawn(stands, picture: lifted(frame), in: room.size, takes: watchingTakes)
      card(in: frame, room: room.size)
        .background(alignment: .topLeading) {
          if let deck, state?.trackpadRoom == true {
            PadStand(
              deck: deck,
              room: room.size,
              display: pinchedDisplay,
              cover: cover,
              presses: state?.padPresses ?? .zero,
              places: padPlaces
            )
            .transition(.opacity)
          }
        }
        .overlay(alignment: .topLeading) {
          if let deck, state?.trackpadRoom == true, let watching = state?.watching {
            DeckTakeControl(bar: watching, take: take)
              .frame(width: deck.width, height: deck.height)
              .offset(x: deck.minX, y: deck.minY)
              .transition(.opacity)
          }
        }
        .overlay(alignment: .topLeading) {
          if let lesson = state?.lesson {
            lessonView(
              lesson,
              place: TrackpadLessonLayout.place(pad: deck),
              picture: shown(lifted(frame)),
              room: room.size,
              foot: hintFoot(frame)
            )
            .transition(lessonFade)
          }
        }
        .overlay(alignment: .topLeading) {
          if let note = padNote, let pad = deck ?? (besideRail ? lifted(frame) : nil) {
            PadNote(words: note)
              .padding(.top, TouchLayout.padNoteInset)
              .frame(width: pad.width, height: pad.height, alignment: .top)
              .offset(x: pad.minX, y: pad.minY)
              .transition(.opacity)
          }
        }
        .overlay(alignment: .topLeading) {
          if besideRail, let places = padPlaces {
            let pad = zoomed ? CGRect(origin: .zero, size: room.size) : lifted(frame)
            PadPlacesView(state: places)
              .frame(width: pad.width, height: pad.height)
              .offset(x: pad.minX, y: pad.minY)
              .transition(.opacity)
          }
        }
    }
    // Watching and controlling switch as one move: the trackpad that comes or goes under the picture, the bar's words
    // and the control ring all on one spring, which takes over from wherever the last switch stood.
    .modifier(ModeSwitchMotion(value: state?.chrome.chosen))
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
    max(.zero, lift - frame.minY)
  }

  // The picture's frame as it stands now, risen clear of a keyboard.
  private func lifted(_ frame: CGRect) -> CGRect {
    frame.offsetBy(dx: .zero, dy: -lift)
  }

  // The card at the picture's frame, and over its ground the picture's own view, which spans the whole room and is
  // told where the picture stands in it, so what fingers do in the room around the picture reaches it.
  private func card(in frame: CGRect, room: CGSize) -> some View {
    Color.clear
      .frame(width: frame.width, height: frame.height)
      .overlay(alignment: .topLeading) {
        picture
          .frame(width: room.width, height: room.height)
          .offset(x: -frame.minX, y: lift - frame.minY)
          .environment(\.pictureFrame, lifted(frame))
      }
      .overlay {
        if let state {
          ViewerOverlay(
            state: state.chrome,
            showsControlNote: state.showsControlNote,
            corner: MainLayout.screenRadius,
            footInset: state.footCover,
            headInset: coveredTop(frame),
            drawsRing: false,
            cardTop: cardTop(frame)
          ) {
            statsFrame = $0
          }
          .clipShape(shape)
        }
      }
      .overlay(alignment: .topTrailing) {
        if let sound = state?.chrome.sound {
          SoundButton(state: sound, press: wantSound)
            .padding(ViewerLayout.soundInset)
            // A card risen clear of a keyboard has its top under the bar: the speaker stays where it can be seen.
            .padding(.top, coveredTop(frame))
            .transition(.opacity)
        }
      }
      .overlay(alignment: cardCorner(placement(frame))) {
        if let state {
          let placed = placement(frame)
          CornerCardCorner(
            state: state.chrome.transfer,
            side: placed.side,
            atTop: placed.atTop,
            fit: placed.fit(at: typeSize),
            primary: act,
            cancel: cancelTransfer
          ) {
            cardHeight = $0
          }
          .frame(width: placed.room.width, height: placed.room.height)
          .padding(CornerCardLayout.inset)
          .padding(placed.atTop ? .top : .bottom, placed.atTop ? coveredTop(frame) : footCover + placed.raise)
        }
      }
      .overlay(alignment: .bottom) {
        if state?.lesson == nil, let hint = state?.hint {
          ControlHint.played(hint)
            .padding(.bottom, hintFoot(frame) + footCover)
        }
      }
      .position(x: frame.midX, y: frame.midY - lift)
  }

  // Where the files card stands on the picture at `frame`, and the room it has there.
  private func placement(_ frame: CGRect) -> CornerCardPlacement {
    CornerCardPlacement.place(
      picture: frame.size,
      foot: footCover,
      head: coveredTop(frame),
      besideRail: besideRail,
      leftHanded: state?.padPlaces.leftHanded ?? false,
      padCorner: padPlaces != nil,
      stats: state?.chrome.statsLines.isEmpty == false ? statsFrame : nil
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

  // How far above the foot of the picture at `frame` the files card's top stands, while it shows at the foot and once
  // it is measured.
  private func cardTop(_ frame: CGRect) -> CGFloat? {
    let placed = placement(frame)
    guard state?.chrome.transfer != nil, cardHeight > .zero, !placed.atTop else {
      return nil
    }
    return CornerCardLayout.inset + placed.raise + cardHeight
  }

  // How far above what covers the foot of the picture at `frame` the line and the lesson's card stand: over the files
  // card while it shows there.
  private func hintFoot(_ frame: CGRect) -> CGFloat {
    guard let top = cardTop(frame) else {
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

  // Zoomed past Fit with the room a trackpad that keeps its pad, the picture's room and the pad under it.
  private func zoomedSplit(in room: CGSize) -> (picture: CGRect, pad: CGRect?)? {
    guard let zoomed = state?.zoomedPad else {
      return nil
    }
    return PadRoom.split(in: room, display: zoomed.display, zoom: zoomed.zoom, cover: cover)
  }

  // While the person watches, whether Take Control stands on the pad; nil while they control.
  private var watchingTakes: Bool? {
    state?.watching == nil ? nil : deckTakes
  }

  // The display's shape a pinch fits the picture by, which the pad follows while the room is a trackpad.
  private var pinchedDisplay: CGSize? {
    guard let state, state.trackpadRoom else {
      return nil
    }
    return state.shape ?? state.zoomedPad?.display
  }

  // What the pad says while the drag lock holds its button, on the trackpad the person controls with, its lesson not on
  // it.
  private var padNote: String? {
    guard let state, state.trackpadRoom, state.lesson == nil, state.watching == nil else {
      return nil
    }
    return state.padNote
  }

  // The pad's corner while it is the trackpad the person controls with and its lesson isn't on it.
  private var padPlaces: PadPlacesState? {
    guard let state, state.trackpadRoom, state.lesson == nil, state.watching == nil else {
      return nil
    }
    return state.padPlaces
  }

  private var lift: CGFloat {
    state?.lift ?? .zero
  }

  // Where the picture stands in its room: at its top where a deck stands under it, a keyboard leaves no room or the
  // rail stands beside it, else with the keys row as one block in the room's middle (``PictureRoom``); beside the rail
  // zoomed past Fit, across the whole room, which runs to the screen's edge then.
  private func fitted(in size: CGSize) -> CGRect {
    guard !(besideRail && zoomed) else {
      return CGRect(origin: .zero, size: size)
    }
    let display = state?.shape ?? .zero
    let here = room.card(size, fits: fits)
    guard here.standsAtTop(display: display) else {
      return here.fitted(display: display)
    }
    return PictureFit.frame(display: display, in: size, top: true)
  }

  // The top of what stands on a keyboard at the room's foot, as a height in the room; nil while no keyboard is up.
  private var cover: CGFloat? {
    room.cover
  }

  // Whether the picture rests zoomed past Fit, where it has the whole room.
  private var zoomed: Bool {
    let past = state?.shownHeight != nil || state?.chrome.scale == .actual
    return past && state?.zoomMoves != true
  }

  private var footCover: CGFloat {
    state?.footCover ?? .zero
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: MainLayout.screenRadius, style: .continuous)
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
    .padding(Spacing.l)
    .background(Palette.page)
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
    .padding(Spacing.l)
    .background(Palette.page)
  }

  #Preview("Beside the rail, the files card in the bottom left corner") {
    PictureCard(state: PreviewStates.mobileFilesCards[1].state, besideRail: true) {
      PreviewStates.mobileStandIn(for: PreviewStates.mobileFilesCards[1].state)
    }
    .frame(width: 640, height: 360)
    .padding(Spacing.l)
    .background(Palette.page)
  }

  #Preview("Paused, dark") {
    PictureCard(state: PreviewStates.mobilePaused) {
      PreviewStates.mobileStandIn(for: PreviewStates.mobilePaused)
    }
    .frame(width: 640, height: 480)
    .padding(Spacing.l)
    .background(Palette.page)
    .preferredColorScheme(.dark)
  }
#endif
