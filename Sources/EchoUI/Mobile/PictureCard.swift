import SwiftUI

/// The Mac's picture as a card on the page's ground: in the shown display's shape, as large as fits the room it is
/// given and at its top (``PictureFit``), so the keys row coming under it never moves it while it still fits, and over
/// it what the Mac's window draws over its picture (``ViewerOverlay``) but the control ring, kept inside the picture's
/// corner. The card's face, edge and shadow (``StageCardLook``) and the control ring are the stage's, drawn round what
/// it shows of the picture, so they follow a zoom as it moves; none is drawn here. Until the display's shape is known
/// the picture has the whole room. It is fitted again whenever its room changes. The picture rounds its own corner
/// (``MainLayout/screenRadius``), so nothing here masks the layer it is drawn into. The control note shows as the state
/// says, and the control hint plays at the picture's foot. Its room ends above the keys row while that shows
/// (``PictureRoom``), so the row covers none of it. While a keyboard covers the room's foot, the card rises as the
/// state says, its top going under the bar, whose ground shows then; the notes and the line stand above what covers its
/// foot. While the room is a trackpad, the room under the picture is drawn as the pad (``DeckRule``,
/// ``TrackpadSurface``), as wide as the picture and with its corner, which dips under a tap that clicks and ends above
/// what a keyboard brings to the room's foot. Watching, the deck is gone while a zoom gives the picture the whole room,
/// from the moment one moves it past Fit till it rests at Fit again, as the stage then shows it over the deck; a
/// trackpad room past Fit keeps its pad, shrinking as the picture grows over it, with the fingers as they pinch
/// (``PadRoom``, ``PadStand``). The trackpad's
/// lesson stands on the pad where it has room, else in a card over the picture's foot (``TrackpadLessonLayout``), and
/// each step passed is felt. While the
/// person watches a Mac they may control, the deck holds the watching card with Take Control, or where the room has no
/// deck, the card's pill stands at the picture's foot in the line's place: one card in one place at a time, which
/// changes its look in place, never animated, as a zoom takes the deck away or gives it back. Watching and controlling
/// switch as one springy move, felt once for each switch the person makes. iOS's own, as the Mac's window places its
/// picture with an AppKit pane inside the window's card; the rule that fits it and what is over it are the Mac's.
struct PictureCard<Picture: View>: View {
  /// The picture's shape and what is over it; nil while no visit is under way.
  let state: MobilePictureState?
  /// The top of what stands on a keyboard at the room's foot, as a height in the room; nil while no keyboard is up.
  var cover: CGFloat?
  /// Whether the picture stands beside the rail (``StageStand``): the rail holds Take Control while watching, and in
  /// Trackpad mode the picture is the pad, its corner and strip on its outer edge.
  var besideRail = false
  /// Skips the rest of the trackpad's lesson.
  var skipLesson: () -> Void = {}
  /// Starts controlling the Mac, as Take Control on the watching card asks.
  var take: () -> Void = {}
  @ViewBuilder let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { room in
      let split = zoomedSplit(in: room.size)
      let frame = split?.picture ?? fitted(in: room.size)
      let deck =
        split == nil
        ? DeckRule.frame(in: room.size, picture: lifted(frame), cover: cover, zoomMoves: zoomMovesDeck)
        : split?.pad
      card(in: frame, room: room.size)
        .background(alignment: .topLeading) {
          if let deck, state?.trackpadRoom == true || state?.watching != nil {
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
          if let lesson = state?.lesson {
            lessonView(
              lesson,
              place: TrackpadLessonLayout.place(pad: deck),
              picture: shown(lifted(frame)),
              room: room.size
            )
            .transition(lessonFade)
          } else if let watching = state?.watching, !besideRail {
            watchingCard(watching, picture: shown(lifted(frame)), deck: deck)
              .transition(switching)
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
    // Watching and controlling switch as one move: the card under the picture, the trackpad it gives way to, the bar's
    // words and the control ring all on one spring, which takes over from wherever the last switch stood.
    .modifier(ModeSwitchMotion(value: state?.chrome.chosen))
    // Felt once for each switch the person makes: from the card, the bar or a key; never as a visit opens, nor as the
    // Mac locks or stops letting this device control it.
    .sensoryFeedback(.impact(weight: .medium), trigger: state?.switches) { old, new in
      MobilePictureState.switchFelt(from: old, to: new)
    }
    // Felt once for each step of the trackpad's lesson the person passes, the last too, as the lesson goes.
    .sensoryFeedback(.success, trigger: state?.lessonSteps, condition: Self.passed)
  }

  // Whether a step of the lesson was passed between two counts of them, rather than a visit beginning.
  private static func passed(_ old: Int?, _ new: Int?) -> Bool {
    guard let old, let new else {
      return false
    }
    return new > old
  }

  // The watching card: in the deck where there is one, else its pill at the picture's foot. As a zoom takes the deck
  // away or gives it back, one look goes and the other stands in its place at once, never both at a time, whatever
  // animation the zoom brings.
  private func watchingCard(_ watching: WatchingCardState, picture: CGRect, deck: CGRect?) -> some View {
    let place = deck ?? picture
    return WatchingCard(card: watching, look: deck == nil ? .pill : .room, take: take)
      .padding(.bottom, deck == nil ? MainLayout.hintBottom + footCover : .zero)
      .frame(width: place.width, height: place.height, alignment: deck == nil ? .bottom : .center)
      .offset(x: place.minX, y: place.minY)
      .id(deck == nil)
      .transition(.identity)
      .transaction(value: deck == nil) { $0.animation = nil }
  }

  // The trackpad's lesson: on the pad where it has room, else in a card over the foot of the picture as it shows, risen
  // clear of what covers the room's foot, and as wide as its words need where the picture shows narrower.
  @ViewBuilder
  private func lessonView(
    _ lesson: TrackpadLessonState,
    place: TrackpadLessonLayout.Place,
    picture: CGRect,
    room: CGSize
  ) -> some View {
    switch place {
    case .pad(let pad):
      TrackpadLessonView(lesson: lesson, look: .pad, skip: skipLesson)
        .frame(width: pad.width, height: pad.height)
        .offset(x: pad.minX, y: pad.minY)
    case .card:
      let card = TrackpadLessonLayout.card(picture: picture, in: room, foot: MainLayout.hintBottom + footCover)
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
            drawsRing: false
          )
          .clipShape(shape)
        }
      }
      .overlay(alignment: .bottom) {
        if state?.lesson == nil, let hint = state?.hint {
          ControlHint.played(hint)
            .padding(.bottom, MainLayout.hintBottom + footCover)
        }
      }
      .position(x: frame.midX, y: frame.midY - lift)
  }

  // The trackpad's lesson fades as it comes and goes, on an animation of its own, as nothing else animates the state
  // that shows it: Skip would put it away at once.
  private var lessonFade: some Transition {
    OpacityTransition()
      .animation(Motion.strong(Motion.crossFade))
  }

  // The watching card coming in as watching begins and going as control does: its words and Take Control grow from a
  // little under their size as they fade in, and shrink back as they fade out; with Reduce Motion they only fade.
  private var switching: some Transition {
    ScaleTransition(reduceMotion ? 1 : WatchingCardLayout.from)
      .combined(with: OpacityTransition())
  }

  // Zoomed past Fit with the room a trackpad that keeps its pad, the picture's room and the pad under it.
  private func zoomedSplit(in room: CGSize) -> (picture: CGRect, pad: CGRect?)? {
    guard let zoomed = state?.zoomedPad else {
      return nil
    }
    return PadRoom.split(in: room, display: zoomed.display, zoom: zoomed.zoom, cover: cover)
  }

  // Whether a zoom past Fit moving the picture takes the deck away: under a watching picture, never under a trackpad,
  // whose pad stays and follows the pinch instead.
  private var zoomMovesDeck: Bool {
    state?.zoomMoves == true && state?.trackpadRoom != true
  }

  // The display's shape a pinch fits the picture by, which the pad follows while the room is a trackpad.
  private var pinchedDisplay: CGSize? {
    guard let state, state.trackpadRoom else {
      return nil
    }
    return state.shape ?? state.zoomedPad?.display
  }

  // The pad's corner and strip while it is the trackpad and its lesson isn't on it.
  private var padPlaces: PadPlacesState? {
    guard let state, state.trackpadRoom, state.lesson == nil else {
      return nil
    }
    return state.padPlaces
  }

  private var lift: CGFloat {
    state?.lift ?? .zero
  }

  // Where the picture stands in its room: fitted at its top, or beside the rail zoomed past Fit, across the whole room,
  // which runs to the screen's edge then.
  private func fitted(in room: CGSize) -> CGRect {
    guard !(besideRail && zoomed) else {
      return CGRect(origin: .zero, size: room)
    }
    return PictureFit.frame(display: state?.shape ?? .zero, in: room, top: true)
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
