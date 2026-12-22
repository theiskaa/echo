import SwiftUI

/// The list of every key and command, open from All Keys at the end of the shortcut keys: its groups in order, each
/// key a cap with its face over its name, four across on a phone, which a tap sends while the list stays open; holding
/// one adds it to the favorites or takes it off them. Add, after the favorites, opens Customize Keys, and Close closes
/// the list. It scrolls, and takes every text size, a key a line at the accessibility sizes.
struct AllKeysList: View {
  let state: AllKeysState
  let send: (KeyRowEvent) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var columnLeast = AllKeysLayout.columnLeast

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: AllKeysLayout.groupGap) {
          ForEach(state.sections) { section in
            group(section)
          }
        }
        .padding(.horizontal, AllKeysLayout.edge)
        .padding(.bottom, AllKeysLayout.groupGap)
      }
      .navigationTitle(state.title)
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button(state.close, systemImage: KeyRowSymbols.close, role: .close) { send(.closeAllKeys) }
        }
      }
    }
  }

  // A group's title, and its keys on a card.
  private func group(_ section: AllKeysSection) -> some View {
    VStack(alignment: .leading, spacing: AllKeysLayout.titleGap) {
      Text(section.title)
        .font(Typography.rowCommandsTitle)
        .foregroundStyle(Colors.secondaryLabel)
        .padding(.horizontal, AllKeysLayout.titleInset)
        .accessibilityAddTraits(.isHeader)
      LazyVGrid(columns: columns, spacing: AllKeysLayout.lineGap) {
        ForEach(section.keys, id: \.key) { cap in
          key(cap)
        }
        if let add = section.add {
          Button(add) {
            send(.closeAllKeys)
            send(.activate(.customize))
          }
          .buttonStyle(AllKeysTileStyle(face: .symbol(KeyRowSymbols.add)))
          .accessibilityHint(state.addHint)
        }
      }
      .padding(AllKeysLayout.groupInset)
      .background(Colors.group, in: .rect(cornerRadius: Radius.group))
    }
  }

  // As many keys across as fit, or one at the accessibility text sizes.
  private var columns: [GridItem] {
    let size: GridItem.Size = typeSize.isAccessibilitySize ? .flexible() : .adaptive(minimum: columnLeast)
    return [GridItem(size, spacing: .zero, alignment: .top)]
  }

  // A key: a tap sends it; held, its menu adds it to the favorites or takes it off.
  private func key(_ cap: KeyRowCap) -> some View {
    let favorite = state.favorites.contains(cap.key)
    return Button(cap.name) {
      send(.activate(cap.key))
    }
    .buttonStyle(AllKeysTileStyle(face: cap.face))
    .accessibilityValue(cap.value ?? "")
    .menuLift(corner: AllKeysLayout.capCorner)
    .contextMenu {
      Button(
        favorite ? state.removeFavorite : state.addFavorite,
        systemImage: favorite ? KeyRowSymbols.unfavorite : KeyRowSymbols.favorite
      ) {
        send(.favorite(cap.key, !favorite))
      }
    }
  }
}

#if DEBUG
  #Preview("Every key, favorites first") {
    AllKeysList(state: PreviewStates.allKeys) { _ in }
  }
#endif
