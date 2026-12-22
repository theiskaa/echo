import SwiftUI

/// The gestures on the Mac's picture on iOS, to look one up in: the choice of a way of pointing, Trackpad or Touch, and
/// under it that way's gestures alone (``GestureWay``). It opens on the way in use, and the choice here changes only
/// what is read. In Help › Gestures' sheet over the window it has a bar with the title and the round ✕; in Settings, a
/// page of its own under Touch, it has the sheet's bar and the look of the sheet's pages. It is iOS's own: the Mac's
/// viewer is driven by the Mac's own trackpad, whose gestures need no list.
struct GestureList: View {
  let state: GestureListState
  /// The look its groups are drawn in.
  var look = FormLook.page
  /// Asks for the trackpad's lesson again.
  let again: () -> Void
  /// Closes its sheet, from the bar with the round ✕; nil where it is a page with a bar of its own.
  let close: (() -> Void)?
  /// Whether the person chose to read Touch's gestures; nil until they choose.
  @State private var touchChosen: Bool?

  var body: some View {
    VStack(spacing: 0) {
      if let close {
        SheetBar(title: state.title, leave: state.close, close: close)
      }
      ScrollView {
        VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
          Picker(state.title, selection: Binding(get: { state.showsTouch(touchChosen) }, set: { touchChosen = $0 })) {
            Text(state.trackpad.name)
              .tag(false)
            Text(state.touch.name)
              .tag(true)
          }
          .pickerStyle(.segmented)
          .labelsHidden()
          GestureWay(way: state.way(touch: touchChosen), look: look, again: again)
        }
        .padding(SettingsLayout.columnInset)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background(Colors.listGround)
  }
}

#if DEBUG
  #Preview("Trackpad's gestures") {
    GestureList(state: PreviewStates.variant(PreviewStates.gestures) { $0.opensOnTouch = false }, again: {}) {}
      .frame(width: 540, height: 760)
  }

  #Preview("Touch's gestures, dark") {
    GestureList(state: PreviewStates.variant(PreviewStates.gestures) { $0.opensOnTouch = true }, again: {}) {}
      .frame(width: 540, height: 760)
      .preferredColorScheme(.dark)
  }
#endif
