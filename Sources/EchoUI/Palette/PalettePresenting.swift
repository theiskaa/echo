import SwiftUI

/// The command palette over the window while it is open, where the room puts it (``PalettePlace``): a sheet from the
/// foot, opening at half the height and rising to the whole once its field takes the keys; or a card in the window's
/// upper third over a light dim, rising into place, which a tap outside closes. Either says when it came on screen and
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
  @State private var chrome = PaletteLayout.fieldHeight * 2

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
              CommandPalette(state: state, place: .card, cardRows: card.rows, send: send)
                .onGeometryChange(for: CGFloat.self) { proxy in
                  proxy.size.height
                } action: { height in
                  // Measured with nothing typed, where the rows take all they are given, so a search that closes the
                  // card up under its field never moves it.
                  if state.query.isEmpty {
                    chrome = height - card.rows
                  }
                }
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
        withAnimation(reduceMotion ? Motion.strong(Motion.crossFade) : Motion.slide) {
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

  // The card rising into place: a fade and a touch of scale, a fade alone with Reduce Motion.
  private var cardMotion: AnyTransition {
    let rises = ScaleTransition(PaletteLayout.cardScale)
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(rises.combined(with: .opacity))
  }
}

#if DEBUG
  #Preview("Over the window, as a card") {
    Palette.page
      .modifier(PalettePresenting(state: PreviewStates.paletteWatching, place: .card) { _ in })
  }
#endif
