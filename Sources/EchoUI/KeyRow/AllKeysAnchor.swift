import SwiftUI

/// The list of every key opening from All Keys while it is open (``AllKeysList``): a popover from the key where the
/// room is wide, as on an iPad, and a sheet of half the screen, pulled up to all of it, where the room is narrow, as on
/// a phone, its page's own ground under it. Closed by Close, a touch outside it or a pull down, it says so. Any other
/// key is as it is.
struct AllKeysAnchor: ViewModifier {
  /// The key it stands on.
  let key: KeyRowKey
  /// The list while it is open; nil while it is closed.
  let list: AllKeysState?
  let send: (KeyRowEvent) -> Void
  // The popover's room, growing with the text.
  @ScaledMetric(relativeTo: .body) private var width = AllKeysLayout.width
  @ScaledMetric(relativeTo: .body) private var height = AllKeysLayout.height

  func body(content: Content) -> some View {
    if key == .allKeys {
      content
        .popover(isPresented: Binding(get: { list != nil }, set: { if !$0 { send(.closeAllKeys) } })) {
          if let list {
            AllKeysList(state: list, send: send)
              .modifier(BarOnTop())
              .frame(idealWidth: width, idealHeight: height)
              .presentationBackground(Colors.page)
              .presentationCompactAdaptation(.sheet)
              .presentationDetents([.medium, .large])
          }
        }
    } else {
      content
    }
  }
}
