import SwiftUI

/// The keys row with the card of the Mac's windows open, and the command palette Actions opens, drawn unseen a moment
/// after the row's place came (``Rehearsal``), so all three come smoothly the first time they are asked for. It holds
/// the person's keys and stands for no Mac's windows, whose pictures it never tells of its own coming and going, and
/// its palette, which is leaving, takes no keys.
struct KeyRowRehearsal<Strip: View>: View {
  let cards: KeyRowCards
  let stacks: Bool

  var body: some View {
    KeyRow<Strip>(state: state, send: { _ in }, strip: nil, stacks: stacks)
      .environment(\.keyRowGlass, nil)
      .environment(nil as WindowPictures?)
      // Its keys are never where a finger finds one.
      .environment(\.keyRowPressFeed, nil)
      .environment(\.keyRowSlideFeed, nil)
      .background { palette }
      .transaction { $0.disablesAnimations = true }
  }

  private var palette: some View {
    CommandPalette(state: rows, room: Self.room, leaves: true) { _ in }
      .frame(width: Self.room.width, height: Self.room.height)
  }

  private var rows: PaletteState {
    PaletteState(
      title: "",
      prompt: "",
      close: "",
      clear: "",
      sections: [
        PaletteSection(
          title: "",
          rows: [PaletteRow(action: .sendFiles, title: "", detail: "", symbol: KeyRowSymbols.command, keys: "")]
        )
      ],
      chosen: .sendFiles,
      typing: true
    )
  }

  // Narrow enough for the palette to have its Close, as on a phone.
  private static var room: CGSize {
    CGSize(width: PaletteLayout.width, height: PaletteLayout.most)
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
