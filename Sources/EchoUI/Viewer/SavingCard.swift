import SwiftUI

/// The card the saving mark opens, in a popover: why the device saves, beside the mark's symbol, under the
/// title a line for each step that holds, and under a mode the person chose, Save Energy's switch with its note, on a
/// group as Settings draws one. In a popover it takes its width, wider at an accessibility text size; as a sheet
/// on a phone, the sheet's whole width, and the sheet stands exactly as tall as it is
/// (``SwiftUI/View/fittedSheet(height:)``). It grows down with its words, and where they are taller than its room, as
/// at the largest text sizes, it scrolls. Esc on a keyboard closes it.
struct SavingCard: View {
  let state: SavingCardState
  let set: (Bool) -> Void
  let close: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  // How tall its words stand, as they last laid out, which a sheet fits.
  @State private var height: CGFloat = .zero

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          self.height = height
        }
      ScrollView {
        content
      }
      .onScrollGeometryChange(for: CGFloat.self) { geometry in
        geometry.contentSize.height
      } action: { _, height in
        self.height = height
      }
    }
    .frame(idealWidth: width, maxWidth: SavingLayout.savingCardMost)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background {
      EscapeKey(title: state.close, action: close)
    }
    .fittedSheet(height: height)
  }

  private var width: CGFloat {
    textSize.isAccessibilitySize ? SavingLayout.savingCardWide : SavingLayout.savingCard
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: SavingLayout.savingCardGap) {
      HStack(alignment: .top, spacing: Spacing.m) {
        Image(systemName: state.symbol)
          .font(Typography.savingSymbol)
          .foregroundStyle(state.tone.color)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: SavingLayout.savingLineGap) {
          Text(state.title)
            .font(Typography.headline)
            .accessibilityAddTraits(.isHeader)
          ForEach(state.lines, id: \.self) { line in
            Text(line)
              .font(Typography.small)
              .foregroundStyle(Colors.secondaryLabel)
          }
        }
      }
      .padding(.horizontal, FormLook.page.titleInset)
      .frame(maxWidth: .infinity, alignment: .leading)
      if let saveEnergy = state.saveEnergy {
        FormGroup(footnote: state.footnote, look: .page) {
          SwitchRow(row: saveEnergy, set: set)
        }
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(SavingLayout.savingCardInset)
  }
}

#if DEBUG
  #Preview("Each reason, light and dark") {
    ScrollView(.horizontal) {
      LightAndDark(alignment: .top) {
        ForEach(PreviewStates.savingCards, id: \.name) { sample in
          SavingCard(state: sample.state, set: { _ in }, close: {})
            .background(Colors.page)
        }
      }
    }
  }
#endif
