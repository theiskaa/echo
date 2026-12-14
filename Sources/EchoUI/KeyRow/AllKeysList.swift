import SwiftUI

/// The list of every key and command, open from All Keys at the end of the shortcut keys: its sections in order, each
/// key a row with its face, its name and a command's keys, which a tap sends while the list stays open; holding one
/// adds it to the favorites or takes it off them. Customize Keys stands at its foot, and Done closes it. It scrolls,
/// and takes every text size, a command's keys going under its name at the largest.
struct AllKeysList: View {
  let state: AllKeysState
  let send: (KeyRowEvent) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    NavigationStack {
      List {
        ForEach(state.sections) { section in
          Section(section.title) {
            ForEach(section.keys, id: \.key) { cap in
              key(cap)
                .listRowBackground(Palette.group)
            }
          }
        }
        Section {
          Button {
            send(.closeAllKeys)
            send(.activate(.customize))
          } label: {
            Label(state.customize, systemImage: KeyRowSymbols.customize)
          }
          .listRowBackground(Palette.group)
        }
      }
      .navigationTitle(state.title)
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button(state.done) { send(.closeAllKeys) }
        }
      }
    }
    .dynamicTypeSize(...DynamicTypeSize.accessibility5)
  }

  // A key's name and a command's keys: side by side, or the keys under the name at the largest text sizes.
  private func words(_ cap: KeyRowCap) -> some View {
    let stacked = typeSize.isAccessibilitySize
    let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    return layout {
      Text(cap.name)
        .font(Typography.body)
        .foregroundStyle(Palette.label)
      if !stacked {
        Spacer(minLength: Spacing.s)
      }
      if let keys = cap.keys {
        Text(keys)
          .font(Typography.body)
          .foregroundStyle(Palette.secondaryLabel)
          .accessibilityHidden(true)
      }
    }
  }

  // A key: a tap sends it; held, its menu adds it to the favorites or takes it off.
  private func key(_ cap: KeyRowCap) -> some View {
    let favorite = state.favorites.contains(cap.key)
    return Button {
      send(.activate(cap.key))
    } label: {
      HStack(spacing: FormLook.rowGap) {
        KeyRowMark(cap: cap)
        words(cap)
      }
    }
    .accessibilityValue(cap.value ?? "")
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
