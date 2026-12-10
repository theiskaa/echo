import SwiftUI

/// A choice among a few, each a tile with its symbols over its name, as iOS's own Settings offers a look: side by side,
/// or one under another where their names don't fit beside each other. The chosen tile is ringed in the accent and its
/// name stands in the label's ink. VoiceOver reads each as a button, the chosen one as selected.
struct ChoiceTiles: View {
  let state: ChoiceTilesState
  let choose: (Int) -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .top, spacing: MobileLayout.choiceGap) {
        tiles
      }
      VStack(spacing: MobileLayout.choiceGap) {
        tiles
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(state.title)
  }

  private var tiles: some View {
    ForEach(state.choices.indices, id: \.self) { place in
      tile(state.choices[place], isChosen: place == state.chosen) {
        choose(place)
      }
    }
  }

  private func tile(_ choice: ChoiceTilesState.Choice, isChosen: Bool, choose: @escaping () -> Void) -> some View {
    Button(action: choose) {
      VStack(spacing: MobileLayout.choiceCaptionGap) {
        HStack(spacing: Spacing.s) {
          ForEach(choice.symbols, id: \.self) { symbol in
            Image(systemName: symbol)
          }
        }
        .font(Typography.choiceSymbol)
        .foregroundStyle(Palette.label)
        .padding(.vertical, MobileLayout.choiceSymbolInset)
        .frame(maxWidth: .infinity, minHeight: MobileLayout.choiceTile)
        .background(Palette.fill, in: RoundedRectangle(cornerRadius: MobileLayout.choiceRadius, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: MobileLayout.choiceRadius, style: .continuous)
            .strokeBorder(isChosen ? Color.accentColor : .clear, lineWidth: MobileLayout.choiceRing)
        }
        .accessibilityHidden(true)
        Text(choice.title)
          .font(Typography.choiceTitle)
          .fontWeight(isChosen ? .semibold : .regular)
          .foregroundStyle(isChosen ? HierarchicalShapeStyle.primary : .secondary)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }
}

#if DEBUG
  #Preview("Pointing, light and dark") {
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        FormGroup(look: .sheet) {
          ChoiceTiles(state: PreviewStates.mobileSettings.touch.pointing) { _ in }
            .padding(Spacing.l)
        }
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
