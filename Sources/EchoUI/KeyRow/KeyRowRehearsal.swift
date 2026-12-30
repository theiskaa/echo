import SwiftUI

/// The keys row with the card of the Mac's windows open, drawn unseen while the person watches (``Rehearsal``), so
/// both come smoothly the first time they are asked for. It holds the person's keys and stands for no Mac's windows.
struct KeyRowRehearsal<Strip: View>: View {
  let cards: KeyRowCards
  let stacks: Bool

  var body: some View {
    KeyRow<Strip>(state: state, send: { _ in }, strip: nil, stacks: stacks)
      .environment(\.keyRowGlass, nil)
      .transaction { $0.disablesAnimations = true }
  }

  private var state: KeyRowState {
    let keys = cards.left + cards.middle + cards.right + cards.shortcuts
    return KeyRowState(
      caps: keys.map { KeyRowCap(key: $0, face: .symbol(KeyRowSymbols.command), name: "") },
      left: cards.left,
      middle: cards.middle,
      right: cards.right,
      shortcuts: cards.shortcuts,
      windows: WindowCardState(
        title: "",
        windows: [.init(id: .zero, title: "", app: "", isFront: true)],
        displays: [DisplayChoice(id: .zero, name: "")],
        menu: "",
        looks: [],
        zoom: "",
        close: ""
      )
    )
  }
}

#if DEBUG
  #Preview("What is drawn unseen") {
    KeyRowRehearsal<EmptyView>(cards: PreviewStates.watchingBar.cards, stacks: false)
      .padding(.top, WindowCardLayout.tallest)
      .padding()
  }
#endif
