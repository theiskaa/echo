import SwiftUI

/// The command palette over the window while it is open, where the room puts it (``PalettePlace``): a sheet from the
/// foot, opening at half the height and rising to the whole once its field takes the keys; or a card in the window's
/// upper third over a light dim, which a tap outside closes. The card comes in a short fade, settling from a touch
/// smaller at its top, and goes in a shorter fade alone, as it answers a key pressed many times a day; with Reduce
/// Motion it only fades. Either says when it came on screen and
/// when it finished leaving, so what was run shows only after every one that came is gone.
struct PalettePresenting: ViewModifier {
  let state: PaletteState?
  let place: PalettePlace
  let send: (PaletteEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The sheet's height, half until the field takes the keys.
  @State private var detent = PresentationDetent.medium
  // Whether the card shows, which lags the state as the card leaves, so its leaving is told once it is done.
  @State private var cardShown = false
  // The card's height but its rows: its field and its hints, as it last laid out.
  @State private var chrome = PaletteLayout.cardFieldHeight * 2

  func body(content: Content) -> some View {
    content
      .sheet(
        isPresented: Binding(get: { place == .sheet && state != nil }, set: { if !$0 { send(.close) } }),
        onDismiss: { send(.dismissed) }
      ) {
        if let state {
          CommandPalette(state: state, place: .sheet, send: send)
            .onAppear { send(.appeared) }
            #if os(iOS)
              .presentationDetents([.medium, .large], selection: $detent)
              .presentationDragIndicator(.visible)
              .presentationBackground(Palette.page)
            #endif
            .onChange(of: state.typing, initial: true) { _, typing in
              if typing {
                detent = .large
              }
            }
        }
      }
      .overlay {
        GeometryReader { room in
          if cardShown, let state {
            let card = PaletteLayout.card(room: room.size.height, chrome: chrome)
            ZStack(alignment: .top) {
              Palette.scrim
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { send(.close) }
                .accessibilityHidden(true)
              CommandPalette(state: state, place: .card, cardRows: card.rows, chrome: { chrome = $0 }, send: send)
                .padding(.top, card.top)
                .padding(.horizontal, Spacing.l)
                .transition(cardMotion)
            }
            .transition(AnyTransition(OpacityTransition()))
          }
        }
      }
      .onChange(of: place == .card && state != nil, initial: true) { _, shows in
        if !shows {
          detent = .medium
        }
        guard shows != cardShown else {
          return
        }
        withAnimation(Motion.strong(shows ? Motion.cardIn : Motion.cardOut)) {
          cardShown = shows
        } completion: {
          if !shows {
            send(.dismissed)
          }
        }
        if shows {
          send(.appeared)
        }
      }
  }

  // The card settling into place from its top as it comes, and only fading as it goes; a fade alone with Reduce
  // Motion.
  private var cardMotion: AnyTransition {
    let fades = AnyTransition(OpacityTransition())
    guard !reduceMotion else {
      return fades
    }
    let settles = ScaleTransition(PaletteLayout.cardScale, anchor: .top)
    return .asymmetric(insertion: AnyTransition(settles.combined(with: .opacity)), removal: fades)
  }
}

#if DEBUG
  #Preview("Over the window, as a card") {
    Palette.page
      .modifier(PalettePresenting(state: PreviewStates.paletteWatching, place: .card) { _ in })
  }
#endif
