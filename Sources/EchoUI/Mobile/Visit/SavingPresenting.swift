import SwiftUI

/// The saving mark's card over the page while it is open (``SavingCard``), on the page's ground: a popover from the
/// mark, or where the room is too narrow for one a sheet as tall as the card. A phone held sideways has the room, and
/// would show a sheet over its whole screen. Esc on a keyboard closes it, as a tap outside it does. It hangs on the
/// page and not on the mark, which is made anew with the bar's words as the page's width changes: iOS 26 closes a sheet
/// with the view it hangs on.
struct SavingPresenting: ViewModifier {
  /// The card while it is open; nil while it is closed.
  let card: SavingCardState?
  /// Where the mark stands in the window.
  let place: CGRect
  let send: (MobileEvent) -> Void

  func body(content: Content) -> some View {
    content
      .background {
        GeometryReader { page in
          let origin = page.frame(in: .global).origin
          Color.clear
            .popover(
              isPresented: Binding(get: { card != nil }, set: { if !$0 { send(.closeSaving) } }),
              attachmentAnchor: .rect(.rect(place.offsetBy(dx: -origin.x, dy: -origin.y)))
            ) {
              if let card {
                SavingCard(state: card, set: { send(.saveEnergy($0)) }, close: { send(.closeSaving) })
                  .modifier(StatusBarAsUnder())
                  .presentationBackground(Colors.page)
                  .presentationCompactAdaptation(horizontal: .sheet, vertical: .popover)
              }
            }
        }
        // Up behind the bar, where the mark stands.
        .ignoresSafeArea()
      }
  }
}
