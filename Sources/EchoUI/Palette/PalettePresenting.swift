import SwiftUI

/// The command palette over the window while it is open: the panel hung near the top over a light dim, which a tap
/// outside closes. It comes at once in a short fade, settling from a touch smaller at its top, and goes in a shorter
/// fade alone, as it answers a key pressed many times a day; with Reduce Motion it only fades. Both are transitions, so
/// a second ⌘K mid-way turns them from where they are. It says when it came on screen and when it finished leaving, so
/// what was run shows only after it is gone.
struct PalettePresenting: ViewModifier {
  let state: PaletteState?
  let send: (PaletteEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // Whether the panel shows, which lags the state as it leaves, so its leaving is told once it is done.
  @State private var shown = false
  // What it last showed, drawn as it fades out after the state is gone.
  @State private var last: PaletteState?

  func body(content: Content) -> some View {
    content
      .overlay {
        // The dim and the panel come and go as two, each with its own transition: one nested in a container that
        // comes would only ride the container's.
        GeometryReader { room in
          ZStack(alignment: .top) {
            if shown, let state = state ?? last {
              Palette.paletteDim
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { send(.close) }
                .accessibilityHidden(true)
                .transition(AnyTransition(OpacityTransition()))
              CommandPalette(state: state, room: room.size, send: send)
                .transition(motion)
            }
          }
        }
      }
      .onChange(of: state, initial: true) { _, now in
        if let now {
          last = now
        }
      }
      .onChange(of: state != nil, initial: true) { _, shows in
        guard shows != shown else {
          return
        }
        withAnimation(Motion.strong(shows ? Motion.cardIn : Motion.cardOut)) {
          shown = shows
        } completion: {
          if !shows {
            last = nil
            send(.dismissed)
          }
        }
        if shows {
          send(.appeared)
        }
      }
  }

  // The panel settling into place from its top as it comes, and only fading as it goes; a fade alone with Reduce
  // Motion.
  private var motion: AnyTransition {
    let fades = AnyTransition(OpacityTransition())
    guard !reduceMotion else {
      return fades
    }
    let settles = ScaleTransition(PaletteLayout.scale, anchor: .top)
    return .asymmetric(insertion: AnyTransition(settles.combined(with: .opacity)), removal: fades)
  }
}

#if DEBUG
  #Preview("Over the window") {
    Palette.page
      .modifier(PalettePresenting(state: PreviewStates.paletteWatching) { _ in })
  }
#endif
