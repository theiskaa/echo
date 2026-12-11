import SwiftUI

/// The Mac's picture as a card on the page's ground: in the shown display's shape, as large as fits the room it is
/// given and at its top (``PictureFit``), so the keys row coming under it never moves it while it still fits, with a
/// card's hairline edge, a soft shadow under it, and over it what the Mac's window draws over its picture
/// (``ViewerOverlay``), kept inside the picture's corner. Until the display's shape is known the picture has the whole
/// room. It is fitted again whenever its room changes. The picture rounds its own corner (``MainLayout/screenRadius``),
/// so nothing here masks the layer it is drawn into, and the shadow comes from the card's ground under it. The control
/// note shows as the state says, and the control hint plays at the picture's foot. Its room ends above the keys row
/// while that shows (``PictureRoom``), so the row covers none of it. While a keyboard covers the room's foot, the card
/// rises as the state says, its top going under the bar, whose ground shows then; the notes and the line stand above
/// what covers its foot. A stage that draws the card's face itself (``MobilePictureState/cardOnStage``) has none here.
/// While the room is a trackpad, the room under the picture is drawn as the deck (``DeckRule``), a quiet field the
/// trackpad's first-use card stands on, which ends above what a keyboard brings to the room's foot and is gone once a
/// zoom gives the picture the whole room.
/// iOS's own, as the Mac's window places its picture with an AppKit pane inside the window's card; the rule that fits
/// it, the card's face and what is over it are the Mac's.
struct PictureCard<Picture: View>: View {
  /// The picture's shape and what is over it; nil while no visit is under way.
  let state: MobilePictureState?
  /// The top of what stands on a keyboard at the room's foot, as a height in the room; nil while no keyboard is up.
  var cover: CGFloat?
  /// Puts the trackpad's first-use card away for good.
  var tipDone: () -> Void = {}
  @ViewBuilder let picture: Picture

  var body: some View {
    GeometryReader { room in
      let frame = PictureFit.frame(display: state?.shape ?? .zero, in: room.size, top: true)
      card(in: frame, room: room.size)
        .background(alignment: .topLeading) {
          if state?.trackpadRoom == true,
            let deck = DeckRule.frame(in: room.size, picture: lifted(frame), cover: cover)
          {
            RoundedRectangle(cornerRadius: MainLayout.screenRadius, style: .continuous)
              .fill(Palette.deck)
              .frame(width: deck.width, height: deck.height)
              .offset(x: deck.minX, y: deck.minY)
              .accessibilityHidden(true)
              .transition(.opacity)
          }
        }
        .overlay(alignment: .topLeading) {
          if let tip = state?.trackpadTip, case .room(let space) = tipPlace(frame, room: room.size) {
            TrackpadTipCard(tip: tip, done: tipDone)
              .frame(width: space.width, height: space.height)
              .offset(x: space.minX, y: space.minY)
              .transition(tipFade)
          }
        }
    }
  }

  // Where the trackpad's card stands in the room: around the picture as it stands now, risen clear of a keyboard,
  // above what stands on one.
  private func tipPlace(_ frame: CGRect, room: CGSize) -> TrackpadTipLayout.Place {
    TrackpadTipLayout.place(in: room, picture: lifted(frame), cover: cover)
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
            drawsRing: !state.ringOnStage,
            softRing: true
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
      .modifier(face)
      .position(x: frame.midX, y: frame.midY - lift)
  }

  // The card's face, edge and shadow, unless the stage draws them round what it shows.
  private var face: PictureCardFace {
    PictureCardFace(drawn: state?.cardOnStage != true)
  }

  // The trackpad's card and its note fade as they come and go, on an animation of their own, as nothing else animates
  // the state that shows them: Got It would put them away at once.
  private var tipFade: some Transition {
    OpacityTransition()
      .animation(Motion.strong(Motion.crossFade))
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
          PreviewStates.mobileStandIn
        }
        .frame(width: 320, height: 240)
      }
    }
    .padding(Spacing.l)
    .background(Palette.page)
  }

  #Preview("Paused, dark") {
    PictureCard(state: PreviewStates.mobilePaused) {
      PreviewStates.mobileStandIn
    }
    .frame(width: 640, height: 480)
    .padding(Spacing.l)
    .background(Palette.page)
    .preferredColorScheme(.dark)
  }
#endif
