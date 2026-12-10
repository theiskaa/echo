import SwiftUI

/// The card the saving mark opens, in a popover: why the device saves, beside the mark's symbol, a line for each step
/// that holds, and Save Energy's switch with its note, on a group as Settings draws one. It takes at most its width,
/// wider at an accessibility text size, and less in a narrower room; it grows down with its words, and where they are
/// taller than its room, as at the largest text sizes, it scrolls. In a taller room than it needs, as a sheet's on a
/// phone, it stands at the top. Esc on a keyboard closes it.
struct SavingCard: View {
  let state: SavingCardState
  let set: (Bool) -> Void
  let close: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
      ScrollView {
        content
      }
    }
    .frame(idealWidth: width, maxWidth: width)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background {
      EscapeKey(title: state.close, action: close)
    }
  }

  private var width: CGFloat {
    textSize.isAccessibilitySize ? MobileLayout.savingCardWide : MobileLayout.savingCard
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: MobileLayout.savingCardGap) {
      VStack(alignment: .leading, spacing: Spacing.s) {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
          Image(systemName: state.symbol)
            .foregroundStyle(state.tone.color)
            .accessibilityHidden(true)
          Text(state.title)
            .accessibilityAddTraits(.isHeader)
        }
        .font(Typography.headline)
        VStack(alignment: .leading, spacing: MobileLayout.savingLineGap) {
          ForEach(state.lines, id: \.self) { line in
            Text(line)
          }
        }
        .font(Typography.small)
        .foregroundStyle(.secondary)
      }
      .padding(.horizontal, FormLook.page.titleInset)
      FormGroup(footnote: state.footnote, look: .page) {
        SwitchRow(row: state.saveEnergy, set: set)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(MobileLayout.savingCardInset)
  }
}

#if DEBUG
  #Preview("Each reason, light and dark") {
    ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: 0) {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
          ForEach(PreviewStates.savingCards, id: \.name) { sample in
            SavingCard(state: sample.state, set: { _ in }, close: {})
              .background(Palette.page)
              .environment(\.colorScheme, scheme)
          }
        }
      }
    }
  }
#endif
