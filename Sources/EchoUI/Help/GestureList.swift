import SwiftUI

/// The gestures on the Mac's picture on iOS, to look one up in: the choice of a way of pointing, Trackpad or Touch, and
/// under it that way's gestures alone (``GestureWay``). It opens on the way in use, and the choice here changes only
/// what is read. It is one page wherever it opens, in the look of a sheet's pages, its title in the sheet's bar: in
/// Settings, under Touch, and in Help › Gestures' sheet over a visit, where the bar has the round ✕ that closes it. It
/// is iOS's own: the Mac's viewer is driven by the Mac's own trackpad, whose gestures need no list.
struct GestureList: View {
  let state: GestureListState
  /// Asks for the trackpad's lesson again.
  let again: () -> Void
  /// Closes its sheet, from the round ✕ in its bar; nil in Settings, where the bar has the way back.
  let close: (() -> Void)?
  /// Whether the person chose to read Touch's gestures; nil until they choose.
  @State private var touchChosen: Bool?

  var body: some View {
    if let close {
      NavigationStack {
        page
          .toolbar {
            ToolbarItem(placement: .primaryAction) {
              Button(state.close, systemImage: MobileBarLayout.leaveSymbol, role: .close, action: close)
                .keyboardShortcut(.cancelAction)
            }
          }
      }
      .modifier(BarOnTop())
    } else {
      page
    }
  }

  private var page: some View {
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
        GestureWay(way: state.way(touch: touchChosen), again: again)
      }
      .padding(SettingsLayout.columnInset)
    }
    .scrollBounceBehavior(.basedOnSize)
    .background(Colors.listGround)
    .sheetPageTitle(state.title)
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
