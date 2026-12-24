import SwiftUI

/// Macs on the home on iOS, a row each: in one card with a thin line between them, or, in the list beside a page, each
/// alone, the chosen one lit. A tap does what the row's end says, at any width, and the info button shows the Mac's
/// page. A row held opens its Mac's menu, whose items are the row's actions in VoiceOver, and shows its editor.
struct HomeMacRows<Menu: View>: View {
  let macs: [HomeMacState]
  /// The row drawn chosen, whose page shows beside the list.
  var chosen: SidebarItem?
  /// Whether the rows share a card.
  let oneCard: Bool
  /// The editor of the Mac being changed, if one is.
  var editor: MacEditorState?
  let send: (MobileEvent) -> Void
  /// A Mac's menu, by its row's identity; empty for a Mac that has none.
  @ViewBuilder let menu: (String) -> Menu
  @Environment(\.dynamicTypeSize) private var textSize
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    VStack(spacing: oneCard ? 0 : MainLayout.rowGap) {
      ForEach(macs, id: \.choiceID) { mac in
        HomeMacRow(
          mac: mac,
          isChosen: chosen == .mac(mac.id),
          nameLines: HomeLayout.nameLines(oneColumn: oneCard),
          corner: HomeLayout.pressCorner(oneColumn: oneCard)
        ) {
          send(.main(mac.action.event(for: mac.id)))
        } info: {
          send(.main(.select(.mac(mac.id))))
        }
        // The card's ground again under the row, which lifts without the card.
        .background(oneCard ? Colors.listCard : .clear)
        .menuLift(corner: HomeLayout.pressCorner(oneColumn: oneCard))
        .contextMenu { menu(mac.id) }
        .accessibilityActions { menu(mac.id) }
        .macEditor(editor, for: .mac(mac.id), at: .onRow, arrowEdge: .trailing, oneColumn: oneCard) {
          send(.settings(.editor($0)))
        }
        .overlay(alignment: .top) {
          if oneCard, mac.id != macs.first?.id {
            Divider()
              .padding(
                .leading,
                HomeLayout.lineInset(tileScale: tileScale, wordsUnder: textSize.isAccessibilitySize)
              )
          }
        }
        .transition(.opacity)
      }
    }
    .background(oneCard ? Colors.listCard : .clear, in: RoundedRectangle(cornerRadius: Radius.group))
    .clipShape(RoundedRectangle(cornerRadius: oneCard ? Radius.group : 0))
  }
}

#if DEBUG
  #Preview("In one card, and each alone with one chosen, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        HomeMacRows(macs: PreviewStates.homeMacs, oneCard: true) { _ in
        } menu: { _ in
        }
        HomeMacRows(macs: PreviewStates.homeMacs, chosen: .mac("Office"), oneCard: false) { _ in
        } menu: { _ in
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
