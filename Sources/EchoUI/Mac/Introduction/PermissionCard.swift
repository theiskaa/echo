import SwiftUI

/// A permission macOS asks the person to turn on, as a card: what it is for, or that it is still off and the rarer fix,
/// then the buttons that move it on, or that it is on. The one to press next has the accent; none is Return's, as
/// Allow… opens System Settings.
struct PermissionCard: View {
  let row: PermissionRowState
  /// Whether its Allow…, or Reopen where that stands alone, is the one to press.
  let isNext: Bool
  /// Whether it has a whole half, or the middle to itself: its parts then stand in its middle.
  let isWhole: Bool
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    layout {
      layoutHead {
        CardTile(symbol: row.symbol, isWhole: isWhole)
        words
      }
      // Its answer stands at its foot, so two cards beside each other have theirs on one line whatever their words.
      Spacer(minLength: IntroductionLayout.permissionAnswerGap)
      answer
        .frame(minHeight: IntroductionLayout.permissionAnswer)
    }
    .padding(IntroductionLayout.cardInset)
    .padding(.vertical, isWhole ? IntroductionLayout.permissionWholeInset : 0)
    .frame(maxWidth: .infinity, minHeight: IntroductionLayout.permission, maxHeight: .infinity, alignment: .top)
    .introductionCard()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(row.title)
  }

  private var words: some View {
    VStack(alignment: isWhole ? .center : .leading, spacing: IntroductionLayout.permissionDetailGap) {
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
    .multilineTextAlignment(isWhole ? .center : .leading)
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
          if let allow {
            allowButton(allow)
          }
          Button(reopen) { send(.reopen) }
            .buttonStyle(.capsule(isNext && allow == nil ? .primary : .plain, .large))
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
    AnyLayout(VStackLayout(alignment: isWhole ? .center : .leading, spacing: 0))
  }

  private var layoutHead: AnyLayout {
    isWhole
      ? AnyLayout(VStackLayout(spacing: Spacing.m))
      : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.m))
  }
}

#if DEBUG
  #Preview("Each state, and alone, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(Array(PreviewStates.introductionPermissions.enumerated()), id: \.offset) { place, row in
          PermissionCard(row: row, isNext: place == 0, isWhole: false) { _ in }
        }
        PermissionCard(row: PreviewStates.introductionPermissions[0], isNext: true, isWhole: true) { _ in }
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(width: IntroductionLayout.boxHalf)
      .padding()
      .background(Colors.card)
    }
  }
#endif
