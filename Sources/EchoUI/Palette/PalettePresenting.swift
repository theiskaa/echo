import SwiftUI

/// The command palette over the window while it is open: the panel hung near the top over a light dim, which a tap
/// outside closes. It comes the moment it is opened, the panel settling from a touch smaller at its top and the dim
/// with it, and its field takes the keys as it does, so the on-screen keyboard rises with it, its rows ending at the
/// keyboard's top all the way. Only the first time that keyboard comes, which holds the app while the system readies
/// it, the field takes the keys once the palette stands, so it is there at once and nothing stops halfway. It goes in a
/// short fade alone, as it answers a key pressed many times a day; with Reduce Motion it only fades, coming and going.
/// It hangs where the room puts it whatever a keyboard covers, which only shortens its rows, past a fold down the
/// middle of the room and over one across it. It says when it came on screen and when it finished leaving, so what was
/// run shows only after it is gone.
struct PalettePresenting: ViewModifier {
  let state: PaletteState?
  /// Whether it is in sight, or coming into it: the window draws the keys row away then, on the same curve.
  @Binding var risen: Bool
  /// How long its field waits for the keys, where they bring up the on-screen keyboard for the first time.
  let keysAfter: Wait
  let send: (PaletteEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.keyboardRoom) private var keyboardRoom
  @Environment(\.keyboardMotion) private var keyboardMotion
  // Whether it stands in the window, which lags the state as it leaves, so its leaving is told once it is done.
  @State private var shown = false
  // Whether it is in sight, or coming into it.
  @State private var seen = false
  // What it last showed, drawn as it fades out after the state is gone.
  @State private var last: PaletteState?
  // How tall the room is whatever a keyboard covers, as it last laid out.
  @State private var whole: CGFloat = .zero

  init(
    state: PaletteState?,
    risen: Binding<Bool> = .constant(false),
    keysAfter: Wait = .paletteKeys(),
    send: @escaping (PaletteEvent) -> Void
  ) {
    self.state = state
    _risen = risen
    self.keysAfter = keysAfter
    self.send = send
  }

  func body(content: Content) -> some View {
    content
      .overlay {
        GeometryReader { room in
          let divisions = room.reserved(divisionsOnly: true)
          let start = ViewerLayout.pastFold(divisions, width: room.size.width)
          let fold = PictureRoom.fold(divisions, height: uncovered(room.size).height)
          ZStack(alignment: .top) {
            if shown, let state = state ?? last {
              Colors.paletteDim
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { send(.close) }
                .accessibilityHidden(true)
                .opacity(seen ? 1 : 0)
              CommandPalette(
                state: state,
                room: uncovered(room.size),
                keyboard: keyboard(over: room.size),
                start: start,
                fold: fold?.lowerBound,
                leaves: self.state == nil,
                keysAfter: state.softKeyboard && keyboardMotion == nil ? keysAfter : nil,
                send: send
              )
              .dynamicTypeSize(...PaletteLayout.largestText(in: uncovered(room.size)))
              // Settling from its top only as it comes: as it goes it only fades.
              .scaleEffect(seen || self.state == nil || reduceMotion ? 1 : PaletteLayout.scale, anchor: .top)
              .opacity(seen ? 1 : 0)
              .padding(.leading, start)
            }
          }
        }
        // The room whatever a keyboard covers, which the panel hangs in, beside the room clear of it, which its rows
        // reach down to as the keyboard moves. Measured from inside the room the keyboard is left out of: from outside
        // it, it measures the room clear of the keyboard, and the panel would hang higher once one is up.
        .background {
          Color.clear
            .onGeometryChange(for: CGFloat.self) { proxy in
              proxy.size.height
            } action: { height in
              whole = height
            }
            .ignoresSafeArea(.keyboard)
        }
      }
      .onChange(of: state, initial: true) { _, now in
        if let now {
          last = now
        }
      }
      .onChange(of: state != nil, initial: true) { _, opens in
        if opens {
          open()
        } else {
          leave()
        }
      }
  }

  private func open() {
    shown = true
    send(.appeared)
    let rises = state?.softKeyboard == true && keyboardRoom == .zero
    withAnimation(reduceMotion ? Motion.reduced : rises ? Motion.paletteShows : Motion.paletteIn) {
      seen = true
      risen = true
    }
  }

  private func leave() {
    guard shown else {
      return
    }
    // Apart from the palette's own fade, whose end says it is gone: a part of the window off screen, as its hidden
    // list, holds on to its change until it next draws.
    withAnimation(Motion.paletteOut) {
      risen = false
    }
    withAnimation(Motion.paletteOut) {
      seen = false
    } completion: {
      shown = false
      last = nil
      send(.dismissed)
    }
  }

  // How far up the foot of a room clear of a keyboard the keyboard covers.
  private func keyboard(over room: CGSize) -> CGFloat {
    max(whole - room.height, .zero)
  }

  // A room clear of a keyboard as it is whatever the keyboard covers.
  private func uncovered(_ room: CGSize) -> CGSize {
    CGSize(width: room.width, height: room.height + keyboard(over: room))
  }
}

#if DEBUG
  #Preview("Over the window") {
    Colors.page
      .modifier(PalettePresenting(state: PreviewStates.paletteWatching) { _ in })
  }
#endif
