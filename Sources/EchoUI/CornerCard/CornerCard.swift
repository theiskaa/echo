import SwiftUI

/// The card in a corner: on the picture while files go to the other Mac or come from it, what goes and how far, with
/// Cancel, or what waits, with Bring, then for a moment how it ended; in the main window while Echo updates, what it
/// is doing, with Update or Retry. Over a picture it is Liquid Glass, as the header's controls are, so what is behind
/// shows through, as wide as its words need in the width offered, which its host keeps to ``CornerCardLayout/width`` at
/// most, its words wrapping beyond it; on iOS it is solid, and on the page's ground as wide as the width offered
/// (``CornerCardFace``), and its buttons go under its words where its line would wrap beside them. Its buttons stay put
/// as its words change; ``CornerCardCorner`` animates the change.
public struct CornerCard: View {
  let state: CornerCardState
  let primary: () -> Void
  let cancel: () -> Void
  let fit: CornerCardFit
  let face: CornerCardFace
  @ScaledMetric(relativeTo: .headline) private var symbol = CornerCardLayout.symbol

  /// Creates the card.
  ///
  /// - Parameters:
  ///   - state: What it shows.
  ///   - fit: How it fits the room it is given (``CornerCardFit``); whole unless said.
  ///   - face: What it is drawn on; glass unless said.
  ///   - primary: Called when the person clicks its action.
  ///   - cancel: Called when the person cancels or dismisses it.
  public init(
    state: CornerCardState,
    fit: CornerCardFit = .whole,
    face: CornerCardFace = .glass,
    primary: @escaping () -> Void,
    cancel: @escaping () -> Void
  ) {
    self.state = state
    self.fit = fit
    self.face = face
    self.primary = primary
    self.cancel = cancel
  }

  /// The view's content.
  public var body: some View {
    padded
      .modifier(CornerCardGround(face: face))
      .dynamicTypeSize(...(fit.short ? CornerCardLayout.shortLargestText : .accessibility5))
  }

  // In the keys row's line, whose height is the row's, a line too long for it goes smaller before it grows the card,
  // and a card grown past the row has a card's padding over and under its words. It has no least height then: a frame
  // with one alone takes the height it is offered, the row's, and lets what is taller out at its edges.
  @ViewBuilder private var padded: some View {
    switch face {
    case .glass, .card, .solid:
      fitted(Typography.callout)
        .padding(CornerCardLayout.padding)
    case .line(let height):
      OfferedHeight(height: height) {
        ViewThatFits(in: .vertical) {
          fitted(Typography.callout)
            .padding(CornerCardLayout.linePadding)
            .frame(minHeight: height)
          fitted(Typography.caption)
            .padding(CornerCardLayout.linePadding)
            .frame(minHeight: height)
          fitted(Typography.caption)
            .padding(CornerCardLayout.grownPadding)
        }
      }
    }
  }

  // Its buttons beside its words, or under them. On iOS a card with something under its line lets that wrap beside its
  // action, and never the line itself.
  @ViewBuilder
  private func fitted(_ line: Font) -> some View {
    if fit.stacked {
      stacked(line)
    } else if face == .glass {
      beside(line)
    } else {
      ViewThatFits(in: .horizontal) {
        beside(line)
        if state.action != nil, state.detail != nil, !fit.short {
          beside(line, wraps: true)
          stacked(line)
        }
      }
    }
  }

  private func beside(_ line: Font, wraps: Bool = false) -> some View {
    HStack(spacing: Spacing.s) {
      changing(line, wraps: wraps)
        .frame(maxWidth: spread, alignment: .leading)
      buttons
    }
  }

  private func stacked(_ line: Font) -> some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      changing(line)
        .frame(maxWidth: spread, alignment: .leading)
      HStack(spacing: Spacing.s) {
        Spacer(minLength: .zero)
        buttons
      }
    }
  }

  // How far its words spread: across the width offered on the page's ground, only as far as they need over a picture.
  private var spread: CGFloat? {
    switch face {
    case .glass, .card: nil
    case .solid, .line: .infinity
    }
  }

  // Where a line too long is cut: on iOS in its middle, inside a long file name, so what happened to the file is kept.
  private var cut: Text.TruncationMode {
    switch face {
    case .glass: .tail
    case .card, .solid, .line: .middle
    }
  }

  // On iOS smaller, and a step smaller again where that keeps a short reason on one line beside the buttons.
  @ViewBuilder
  private func detailWords(_ detail: String) -> some View {
    switch face {
    case .glass:
      Text(detail)
        .font(Typography.small)
    case .card, .solid, .line:
      ViewThatFits(in: .horizontal) {
        Text(detail)
          .font(Typography.caption)
        Text(detail)
          .font(Typography.captionTight)
        Text(detail)
          .font(Typography.caption)
      }
    }
  }

  // A new message replaces the words whole, fading over the last; progress within one changes in place.
  private func changing(_ line: Font, wraps: Bool = false) -> some View {
    ZStack(alignment: .leading) {
      words(line, wraps: wraps)
        .id(state.line)
        .transition(.opacity)
    }
  }

  @ViewBuilder private var buttons: some View {
    if let action = state.action {
      Button(action, action: primary)
        .buttonStyle(.capsule(face.action(state.mark, isQuiet: state.actionIsQuiet), .small))
        .fixedSize(horizontal: true, vertical: false)
    }
    if let cancel = state.cancel {
      Button {
        self.cancel()
      } label: {
        Image(systemName: "xmark")
          .font(Typography.small.weight(.semibold))
          .foregroundStyle(.secondary)
      }
      .buttonStyle(.circle(.quiet, .small))
      .help(cancel)
      .accessibilityLabel(cancel)
    }
  }

  private func words(_ line: Font, wraps: Bool) -> some View {
    HStack(spacing: Spacing.s) {
      mark
        .font(Typography.headline)
        .frame(width: symbol, height: symbol)
      sentences(line, wraps: wraps)
        .frame(maxWidth: spread, alignment: .leading)
      if let percent = state.percent {
        // Digits change in place, as a download's do: rolled, a percent that moves several times a second was always
        // mid-roll, and 99 to 100 read as the number going blank and coming back. Laid over the widest it gets, so
        // the card keeps its width and its line doesn't wrap again as the percent gains a digit.
        ZStack(alignment: .trailing) {
          if let widest = state.widestPercent {
            Text(widest)
              .hidden()
          }
          Text(percent)
        }
        .font(Typography.small.monospacedDigit())
        .foregroundStyle(.secondary)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.updatesFrequently)
  }

  // Where what is under the line wraps, the line alone says how wide the two want to be.
  private func sentences(_ line: Font, wraps: Bool) -> some View {
    VStack(alignment: .leading, spacing: Spacing.xxs) {
      Text(state.line)
        .font(line.weight(.semibold))
        .foregroundStyle(.primary)
        .lineLimit(fit.short ? 1 : state.lineLimit)
        .truncationMode(cut)
      if let detail = state.detail, !fit.short {
        detailWords(detail)
          .foregroundStyle(.secondary)
          .frame(idealWidth: wraps ? .zero : nil, maxWidth: wraps ? .infinity : nil, alignment: .leading)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }

  @ViewBuilder private var mark: some View {
    switch state.mark {
    case .offered:
      Image(systemName: "arrow.down.circle.fill")
        .foregroundStyle(Colors.acting)
    case .going:
      if let progress = state.progress {
        ProgressRing(value: progress)
      } else {
        ProgressView()
          .controlSize(.mini)
      }
    case .done:
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(Colors.live)
    case .problem:
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Colors.waiting)
    }
  }
}

#if DEBUG
  @MainActor private func transferCard(_ state: CornerCardState) -> some View {
    CornerCard(state: state, primary: {}, cancel: {})
      .frame(maxWidth: CornerCardLayout.width)
      .padding()
      .background(.teal)
  }

  #Preview("On iOS: over a picture, across the ground and in the keys row's line; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([CornerCardFace.card, .solid, .line(height: KeyRowLayout.key)], id: \.self) { face in
          CornerCard(state: PreviewStates.mobileBring, face: face, primary: {}, cancel: {})
        }
      }
      .frame(width: CornerCardLayout.width)
      .padding()
      .background(Colors.page)
    }
  }

  #Preview("Sending one file, light") {
    transferCard(PreviewStates.sendingOne)
      .preferredColorScheme(.light)
  }

  #Preview("Sending one file, dark") {
    transferCard(PreviewStates.sendingOne)
      .preferredColorScheme(.dark)
  }

  #Preview("Sending several, one more waiting") {
    transferCard(PreviewStates.sendingSeveral)
  }

  #Preview("Getting promised files") {
    transferCard(PreviewStates.gettingPromised)
  }

  #Preview("Dropped where it was let go, light") {
    transferCard(PreviewStates.droppedThere)
      .preferredColorScheme(.light)
  }

  #Preview("Dropped where it was let go, dark") {
    transferCard(PreviewStates.droppedThere)
      .preferredColorScheme(.dark)
  }

  #Preview("Saved into the folder there, links left out") {
    transferCard(PreviewStates.savedThere)
  }

  #Preview("Shown in Finder there") {
    transferCard(PreviewStates.shownThere)
  }

  #Preview("A paste on its way") {
    transferCard(PreviewStates.pasteSending)
  }

  #Preview("Pasted there, light") {
    transferCard(PreviewStates.pastedThere)
      .preferredColorScheme(.light)
  }

  #Preview("Pasted there, dark") {
    transferCard(PreviewStates.pastedThere)
      .preferredColorScheme(.dark)
  }

  #Preview("Over what comes by itself: Bring, light") {
    transferCard(PreviewStates.offeredToBring)
      .preferredColorScheme(.light)
  }

  #Preview("Over what comes by itself: Bring, dark") {
    transferCard(PreviewStates.offeredToBring)
      .preferredColorScheme(.dark)
  }

  #Preview("Getting a copy from the other Mac") {
    transferCard(PreviewStates.gettingCopy)
  }

  #Preview("Copied from the other Mac") {
    transferCard(PreviewStates.copiedFrom)
  }

  #Preview("On the pad: going, waiting for Bring, and not sent; light and dark") {
    LightAndDark(spacing: Spacing.l) {
      VStack(spacing: Spacing.m) {
        ForEach([PreviewStates.sendingOne, PreviewStates.offeredToBring, PreviewStates.transferNotSent], id: \.line) {
          CornerCard(state: $0, face: .solid, primary: {}, cancel: {})
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }

  #Preview("Not sent") {
    transferCard(PreviewStates.transferFailed)
  }

  #Preview("Updating: every step, light and dark") {
    LightAndDark(spacing: Spacing.l) {
      VStack(alignment: .trailing, spacing: Spacing.m) {
        ForEach(
          [
            PreviewStates.updateChecking, PreviewStates.updateCurrent, PreviewStates.updateAvailable,
            PreviewStates.updateDownloading, PreviewStates.updateVerifying, PreviewStates.updatePreparing,
            PreviewStates.updateWaiting, PreviewStates.updateReopening, PreviewStates.updateFailed,
          ],
          id: \.line
        ) { state in
          CornerCard(state: state, primary: {}, cancel: {})
            .frame(maxWidth: CornerCardLayout.width, alignment: .trailing)
        }
      }
      .padding()
      .background(.teal)
    }
  }
#endif
