import SwiftUI

/// The list of every key opening from All Keys while it is open (``AllKeysList``): a popover from the key where the
/// room is wide, as on an iPad, and a sheet of half the screen, pulled up to all of it, where the room is narrow, as
/// on a phone, its page's own ground under it. Closed by Done, a touch outside it or a pull down, it says so. Any other
/// key is as it is.
struct AllKeysAnchor: ViewModifier {
  /// The key it stands on.
  let key: KeyRowKey
  /// The list while it is open; nil while it is closed.
  let list: AllKeysState?
  let send: (KeyRowEvent) -> Void
  // The popover's room, growing with the text.
  @ScaledMetric(relativeTo: .body) private var width = KeyRowLayout.allKeysWidth
  @ScaledMetric(relativeTo: .body) private var height = KeyRowLayout.allKeysHeight

  func body(content: Content) -> some View {
    if key == .allKeys {
      content
        .popover(isPresented: Binding(get: { list != nil }, set: { if !$0 { send(.closeAllKeys) } })) {
          if let list {
            AllKeysList(state: list, send: send)
              .frame(idealWidth: width, idealHeight: height)
              .presentationBackground(Palette.page)
              .presentationCompactAdaptation(.sheet)
              .presentationDetents([.medium, .large])
          }
        }
    } else {
      content
    }
  }
}
