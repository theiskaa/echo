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
/// foot. While the room is a trackpad, the room under the picture is drawn as the deck (``DeckRule``), the pad's
/// surface (``TrackpadSurface``) the trackpad's first-use card stands on, which dips under a tap that clicks, ends
/// above what a keyboard brings to the room's foot and is gone once a zoom gives the picture the whole room. While the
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
  /// Puts the trackpad's first-use card away for good.
  var tipDone: () -> Void = {}
  /// Starts controlling the Mac, as Take Control on the watching card asks.
  var take: () -> Void = {}
  @ViewBuilder let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { room in
      let frame = PictureFit.frame(display: state?.shape ?? .zero, in: room.size, top: true)
      let deck = DeckRule.frame(in: room.size, picture: lifted(frame), cover: cover)
      card(in: frame, room: room.size)
        .background(alignment: .topLeading) {
          if let deck, state?.trackpadRoom == true || state?.watching != nil {
            TrackpadSurface(presses: state?.padPresses ?? .zero, word: state?.padWord)
              .frame(width: deck.width, height: deck.height)
              .offset(x: deck.minX, y: deck.minY)
              .transition(.opacity)
          }
        }
        .overlay(alignment: .topLeading) {
          if let tip = state?.trackpadTip, case .room(let space) = tipPlace(frame, room: room.size) {
            TrackpadTipCard(tip: tip, done: tipDone)
              .frame(width: space.width, height: space.height)
              .offset(x: space.minX, y: space.minY)
              .transition(tipFade)
          } else if let watching = state?.watching {
            watchingCard(watching, picture: shown(lifted(frame)), deck: deck)
              .transition(switching)
          }
        }
    }
    // Watching and controlling switch as one move: the card under the picture, the trackpad it gives way to, the bar's
    // words and the control ring all on one spring, which takes over from wherever the last switch stood.
    .animation(reduceMotion ? Motion.reduced : Motion.modeChange, value: state?.chrome.chosen)
    // Felt once for each switch the person makes: from the card, the bar or a key; never as a visit opens, nor as the
    // Mac locks or stops letting this device control it.
    .sensoryFeedback(.impact(weight: .medium), trigger: state?.switches) { old, new in
      MobilePictureState.switchFelt(from: old, to: new)
    }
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

  // Where the trackpad's card stands in the room: around the picture as it stands now, risen clear of a keyboard,
  // above what stands on one.
  private func tipPlace(_ frame: CGRect, room: CGSize) -> TrackpadTipLayout.Place {
    TrackpadTipLayout.place(in: room, picture: lifted(frame), cover: cover)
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
        if let tip = state?.trackpadTip, tipPlace(frame, room: room) == .note {
          TrackpadTipNote(tip: tip, done: tipDone)
            .padding(.bottom, MainLayout.hintBottom + footCover)
            .transition(tipFade)
        } else if let hint = state?.hint {
          ControlHint.played(hint)
            .padding(.bottom, MainLayout.hintBottom + footCover)
        }
      }
      .position(x: frame.midX, y: frame.midY - lift)
  }

  // The trackpad's card and its note fade as they come and go, on an animation of their own, as nothing else animates
  // the state that shows them: Got It would put them away at once.
  private var tipFade: some Transition {
    OpacityTransition()
      .animation(Motion.strong(Motion.crossFade))
  }

  // The watching card coming in as watching begins and going as control does: its words and Take Control grow from a
  // little under their size as they fade in, and shrink back as they fade out; with Reduce Motion they only fade.
  private var switching: some Transition {
    ScaleTransition(reduceMotion ? 1 : WatchingCardLayout.from)
      .combined(with: OpacityTransition())
  }

  private var lift: CGFloat {
    state?.lift ?? .zero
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
