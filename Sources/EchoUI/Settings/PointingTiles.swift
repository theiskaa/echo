import SwiftUI

/// The ways to point, each a tile with its scene over its name, as iOS's own Settings offers a look: side by side,
/// or one under another where text is at an accessibility size and their names don't fit beside each other. Every name
/// stands on one line, all of one size: below those sizes, the largest that fits the longest of them in a tile's width.
/// A tile's ground is soft, lit from above. The chosen tile is ringed in the accent, its ground and its scene are in
/// the accent too, and its name stands in the label's ink. VoiceOver reads each as a button, the chosen one as
/// selected, with what it does where that is said.
struct PointingTiles: View {
  let state: PointingTilesState
  /// What the chosen way does, which VoiceOver reads with its tile; nil where nothing says it.
  var chosenDoes: String?
  let choose: (Int) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    ViewThatFits(in: .horizontal) {
      across(names: textSize)
      if textSize.isAccessibilitySize {
        VStack(spacing: PointingLayout.choiceGap) {
          tiles(names: textSize)
        }
      } else {
        across(names: .xxLarge)
        across(names: .xLarge)
        across(names: .large)
        across(names: .small)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(state.title)
  }

  // The tiles side by side, their names no larger than `largest`.
  private func across(names largest: DynamicTypeSize) -> some View {
    HStack(alignment: .top, spacing: PointingLayout.choiceGap) {
      tiles(names: largest)
    }
  }

  private func tiles(names largest: DynamicTypeSize) -> some View {
    ForEach(state.choices.indices, id: \.self) { place in
      tile(state.choices[place], isChosen: place == state.chosen, names: largest) {
        choose(place)
      }
    }
  }

  private func tile(
    _ choice: PointingTilesState.Choice,
    isChosen: Bool,
    names largest: DynamicTypeSize,
    choose: @escaping () -> Void
  ) -> some View {
    Button(action: choose) {
      VStack(spacing: PointingLayout.choiceCaptionGap) {
        PointingScene(ways: choice.ways, isChosen: isChosen)
          .padding(.vertical, PointingLayout.choiceSceneInset)
          .frame(maxWidth: .infinity, minHeight: PointingLayout.choiceTile)
          .background(Colors.choiceLight, in: outline)
          .background(isChosen ? Colors.accentSoft : Colors.fill, in: outline)
          .overlay {
            outline
              .strokeBorder(isChosen ? Color.accentColor : .clear, lineWidth: PointingLayout.choiceRing)
          }
        name(choice.title, isChosen: isChosen)
          .dynamicTypeSize(...largest)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
    .accessibilityValue(isChosen ? chosenDoes ?? "" : "")
  }

  // A way's name on one line. Every name asks for the room of the longest, drawn as the chosen one is, as the tiles
  // share the width evenly: so they stand side by side only where each fits.
  private func name(_ title: String, isChosen: Bool) -> some View {
    ZStack {
      ForEach(state.choices, id: \.title) { choice in
        Text(choice.title)
          .fontWeight(.semibold)
          .hidden()
      }
      Text(title)
        .fontWeight(isChosen ? .semibold : .regular)
        .foregroundStyle(isChosen ? HierarchicalShapeStyle.primary : .secondary)
    }
    .font(Typography.choiceTitle)
    .lineLimit(1)
  }

  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: PointingLayout.choiceRadius, style: .continuous)
  }
}

#if DEBUG
  #Preview("Pointing, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        PointingTiles(state: PreviewStates.mobileSettings.touch.pointing) { _ in }
          .padding(Spacing.l)
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
