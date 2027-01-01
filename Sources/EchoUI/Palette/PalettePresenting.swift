import SwiftUI

/// The command palette over the window while it is open: the panel hung near the top over a light dim, which a tap
/// outside closes. It comes the moment it is opened, the panel settling from a touch smaller at its top and the dim
/// with it, and its field takes the keys as it does, so the on-screen keyboard rises with it, its rows ending at the
/// keyboard's top all the way. Only the first time that keyboard comes, which holds the app while the system readies
/// it, the field takes the keys once the palette stands, so it is there at once and nothing stops halfway. It goes in a
/// short fade alone, as it answers a key pressed many times a day; with Reduce Motion it only fades, coming and going.
/// It hangs where the room puts it whatever a keyboard covers, which only shortens its rows, past a fold down the
/// middle of the room and over one across it, and up in the status bar's strip where a visit hides that and the room is
/// low. It says when it came on screen and when it finished leaving, so what was run shows only after it is gone.
struct PalettePresenting: ViewModifier {
  let state: PaletteState?
  /// Whether it is in sight, or coming into it: the window draws the keys row away then, on the same curve.
  @Binding var risen: Bool
  /// How far up an on-screen keyboard covered the page as the palette opened, which the page keeps room for until the
  /// palette is gone and that keyboard is back; nil while it isn't there. The keyboard that comes for its field, and
  /// its fall, move nothing under it so, and what comes back there as it goes comes back where it rests.
  @Binding var pageKeyboard: CGFloat?
  /// How long its field waits for the keys, where they bring up the on-screen keyboard for the first time.
  let keysAfter: Wait
  /// How long the page's own keyboard may take to come back once the palette is gone.
  let keyboardBack: Wait
  let send: (PaletteEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.keyboardRoom) private var keyboardRoom
  @Environment(\.hidesStatusBar) private var hidesStatusBar
  @Environment(\.keyboardMotion) private var keyboardMotion
  // Whether it stands in the window, which lags the state as it leaves, so its leaving is told once it is done.
  @State private var shown = false
  // Whether it is in sight, or coming into it.
  @State private var seen = false
  // Whether the page's own keyboard is on its way back up, now that the palette is gone.
  @State private var keyboardReturns = false
  // What it last showed, drawn as it fades out after the state is gone.
  @State private var last: PaletteState?
  // How tall the room is whatever a keyboard covers, as it last laid out.
  @State private var whole: CGFloat = .zero

  init(
    state: PaletteState?,
    risen: Binding<Bool> = .constant(false),
    pageKeyboard: Binding<CGFloat?> = .constant(nil),
    keysAfter: Wait = .paletteKeys(),
    keyboardBack: Wait = .pageKeyboard(),
    send: @escaping (PaletteEvent) -> Void
  ) {
    self.state = state
    _risen = risen
    _pageKeyboard = pageKeyboard
    self.keysAfter = keysAfter
    self.keyboardBack = keyboardBack
    self.send = send
  }

  func body(content: Content) -> some View {
    content
      .overlay {
        GeometryReader { room in
          let divisions = room.reserved(divisionsOnly: true)
          let start = ViewerLayout.pastFold(divisions, width: room.size.width)
          let clear = uncovered(room.size)
          let fold = PictureRoom.fold(divisions, height: clear.height)
          let strip = freeStrip(over: room)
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
                room: CGSize(width: clear.width, height: clear.height + strip),
                keyboard: keyboard(over: room.size),
                start: start,
                fold: fold.map { $0.lowerBound + strip },
                leaves: self.state == nil,
                keysAfter: state.softKeyboard && keyboardMotion == nil ? keysAfter : nil,
                send: send
              )
              .dynamicTypeSize(...PaletteLayout.largestText(in: clear))
              // Settling from its top only as it comes: as it goes it only fades.
              .scaleEffect(seen || self.state == nil || reduceMotion ? 1 : PaletteLayout.scale, anchor: .top)
              .opacity(seen ? 1 : 0)
              .padding(.leading, start)
              .padding(.top, -strip)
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
      .onChange(of: keyboardRoom) { _, room in
        if keyboardReturns, room > .zero {
          followKeyboard()
        }
      }
      .task(id: keyboardReturns) {
        if keyboardReturns, await keyboardBack.lasts() {
          followKeyboard()
        }
      }
  }

  private func open() {
    shown = true
    keyboardReturns = false
    pageKeyboard = pageKeyboard ?? keyboardRoom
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
      // Opened again before it went.
      guard !seen else {
        return
      }
      shown = false
      last = nil
      send(.dismissed)
      if let pageKeyboard, pageKeyboard > .zero {
        keyboardReturns = true
      } else {
        pageKeyboard = nil
      }
    }
  }

  // The page follows the keyboard again: its own, back up where it was, or none, down to its foot.
  private func followKeyboard() {
    keyboardReturns = false
    withAnimation(keyboardMotion) {
      pageKeyboard = nil
    }
  }

  // How far up the foot of a room clear of a keyboard the keyboard covers.
  private func keyboard(over room: CGSize) -> CGFloat {
    max(whole - room.height, .zero)
  }

  // How tall the status bar's strip over a low room is, where the bar is hidden: 82 pt on a folded phone on its side
  // (iPhone Duo, iOS 27.2), the picture's anyway.
  private func freeStrip(over room: GeometryProxy) -> CGFloat {
    hidesStatusBar && PaletteLayout.crowded(uncovered(room.size)) ? room.safeAreaInsets.top : .zero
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
