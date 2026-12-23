import SwiftUI

/// A permission macOS asks the person to turn on, as a card: what it is for, or that it is still off and the rarer fix,
/// then the buttons that move it on, or that it is on. The one to press next has the accent; none is Return's, as
/// Allow… opens System Settings.
struct PermissionCard: View {
  let row: PermissionRowState
  /// Whether its Allow… is the one to press.
  let isNext: Bool
  /// Whether it is the only card, its parts then in the middle of a whole half.
  let isAlone: Bool
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    layout {
      layoutHead {
        Tile(
          symbol: row.symbol,
          side: IntroductionLayout.permissionTile,
          iconSize: IntroductionLayout.permissionTileIcon,
          shape: .square,
          corner: IntroductionLayout.permissionTileCorner
        )
        words
      }
      if !isAlone {
        Spacer(minLength: IntroductionLayout.permissionAnswerGap)
      }
      answer
        .frame(minHeight: IntroductionLayout.permissionAnswer)
    }
    .padding(IntroductionLayout.cardInset)
    .frame(maxWidth: .infinity, minHeight: IntroductionLayout.permission, maxHeight: .infinity, alignment: alignment)
    .introductionCard()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(row.title)
  }

  private var words: some View {
    VStack(alignment: isAlone ? .center : .leading, spacing: IntroductionLayout.permissionDetailGap) {
      Text(row.title)
        .font(Typography.headline)
        .foregroundStyle(Colors.label)
      Text(row.detail)
        .font(Typography.small)
        .foregroundStyle(row.isWarning ? Colors.label : Colors.secondaryLabel)
      if let hint = row.hint {
        Text(hint)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
    }
    .multilineTextAlignment(isAlone ? .center : .leading)
    .fixedSize(horizontal: false, vertical: true)
  }

  @ViewBuilder private var answer: some View {
    Group {
      switch row.status {
      case .on(let on):
        OnStatus(text: on)
          .transition(MarkEntrance.landing(still: reduceMotion))
      case .allow(let allow):
        allowButton(allow)
      case .reopen(let reopen, let allow):
        HStack(spacing: Spacing.s) {
          allowButton(allow)
          Button(reopen) { send(.reopen) }
            .buttonStyle(.capsule(.plain, .large))
        }
      case .reopening(let reopening):
        WorkingStatus(text: reopening)
      }
    }
    // The answer changes as macOS reports it, in one soft step.
    .animation(Motion.strong(Motion.crossFade), value: row.status)
  }

  private func allowButton(_ title: String) -> some View {
    Button(title) { send(.allow(row.id)) }
      .buttonStyle(.capsule(isNext ? .primary : .plain, .large))
      .accessibilityValue(row.title)
  }

  private var layout: AnyLayout {
    isAlone
      ? AnyLayout(VStackLayout(spacing: Spacing.l))
      : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
  }

  private var layoutHead: AnyLayout {
    isAlone
      ? AnyLayout(VStackLayout(spacing: Spacing.m))
      : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.m))
  }

  private var alignment: Alignment {
    isAlone ? .center : .topLeading
  }
}

#if DEBUG
  #Preview("Each state, and alone, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(Array(PreviewStates.introductionPermissions.enumerated()), id: \.offset) { place, row in
          PermissionCard(row: row, isNext: place == 0, isAlone: false) { _ in }
        }
        PermissionCard(row: PreviewStates.introductionPermissions[0], isNext: true, isAlone: true) { _ in }
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(width: IntroductionLayout.drawnHalf)
      .padding()
      .background(Colors.card)
    }
  }
#endif
