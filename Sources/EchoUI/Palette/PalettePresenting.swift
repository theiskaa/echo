import SwiftUI

/// The command palette over the window while it is open: the panel hung near the top over a light dim, which a tap
/// outside closes. It stands in the window from its open, its field taking the keys at once, but comes into sight only
/// as the on-screen keyboard its field brings up does, on the keyboard's own curve, the panel settling from a touch
/// smaller at its top and the dim with it, so the three read as one move. With no such keyboard, as with a hardware
/// keyboard or one already up, it comes at once on a spring of its own. It goes in a short fade alone, as it answers a
/// key pressed many times a day; with Reduce Motion it only fades, coming and going. It hangs where the room puts it
/// whatever a keyboard covers, which only shortens its rows, past a fold down the middle of the room and over one
/// across it. It says when it came on screen and when it finished leaving, so what was run shows only after it is gone.
struct PalettePresenting: ViewModifier {
  let state: PaletteState?
  /// Whether it is in sight, or coming into it: the window draws the keys row away then, on the same curve.
  @Binding var risen: Bool
  /// How long it waits unseen for the on-screen keyboard before it comes alone.
  let wait: Wait
  let send: (PaletteEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.keyboardRoom) private var keyboardRoom
  @Environment(\.keyboardMotion) private var keyboardMotion
  // Whether it stands in the window, in sight or not, which lags the state as it leaves, so its leaving is told once it
  // is done.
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
    wait: Wait = .paletteKeyboard(),
    send: @escaping (PaletteEvent) -> Void
  ) {
    self.state = state
    _risen = risen
    self.wait = wait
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
      .onChange(of: keyboardRoom) { _, room in
        if waits, room > .zero {
          rise(on: keyboardMotion ?? Motion.paletteIn)
        }
      }
      .task(id: waits) {
        guard waits else {
          return
        }
        // Its field never brought the keyboard up: it comes alone.
        if await wait.lasts(), waits {
          rise(on: Motion.paletteIn)
        }
      }
  }

  // Whether it stands unseen, waiting for the on-screen keyboard to come up.
  private var waits: Bool {
    shown && !seen && state?.softKeyboard == true
  }

  // It stands in the window, its field taking the keys as it does, and comes into sight now unless the on-screen
  // keyboard is coming up, which it comes with.
  private func open() {
    shown = true
    send(.appeared)
    if state?.softKeyboard != true || keyboardRoom > .zero {
      rise(on: Motion.paletteIn)
    }
  }

  private func rise(on animation: Animation) {
    withAnimation(reduceMotion ? Motion.reduced : animation) {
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
