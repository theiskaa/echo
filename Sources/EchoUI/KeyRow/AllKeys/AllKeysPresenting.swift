import SwiftUI

/// The list of every key over the page while it is open (``AllKeysList``): a popover from All Keys, where it stands
/// (``AllKeysPlace``), where the room is wide, as on an iPad, and a sheet of half the screen, pulled up to all of it,
/// where the room is narrow, as on a phone, its page's own ground under it. Closed by Close, a touch outside it or a
/// pull down, it says so. It hangs on the page and not on the key, which goes between the row and the rail as a phone
/// turns: iOS 26 closes a sheet with the view it hangs on, and opens it again from the next.
struct AllKeysPresenting: ViewModifier {
  /// The list while it is open; nil while it is closed.
  let list: AllKeysState?
  let send: (KeyRowEvent) -> Void
  // The popover's room, growing with the text.
  @ScaledMetric(relativeTo: .body) private var width = AllKeysLayout.width
  @ScaledMetric(relativeTo: .body) private var height = AllKeysLayout.height

  func body(content: Content) -> some View {
    content
      .backgroundPreferenceValue(AllKeysPlace.self) { place in
        GeometryReader { page in
          let divisions = page.reserved(divisionsOnly: true)
          let key = place.map { page[$0] } ?? .zero
          let most = AllKeysLayout.most(over: key, in: page.size, clear: divisions)
          Color.clear
            .popover(
              isPresented: Binding(get: { list != nil }, set: { if !$0 { send(.closeAllKeys) } }),
              attachmentAnchor: .rect(.rect(key))
            ) {
              if let list {
                AllKeysList(state: list, send: send)
                  .modifier(BarOnTop())
                  .modifier(StatusBarAsUnder())
                  .frame(idealWidth: min(width, most.width), idealHeight: min(height, most.height))
                  .presentationBackground(Colors.page)
                  .presentationCompactAdaptation(.sheet)
                  .presentationDetents([.medium, .large])
              }
            }
        }
      }
  }
}
