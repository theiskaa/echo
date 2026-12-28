import SwiftUI

/// The banner on the shared Mac while another Mac is connected, with Stop; when this Mac can't give what was asked, a
/// row saying so with the step that fixes it; and while the Mac connected asks to hear this one, a row asking the
/// person, with Don't Allow and Allow.
public struct BannerView: View {
  let state: BannerState
  let send: (BannerEvent) -> Void

  /// Creates the banner.
  public init(state: BannerState, send: @escaping (BannerEvent) -> Void) {
    self.state = state
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    VStack(alignment: .leading, spacing: ApprovalLayout.iconGap) {
      HStack(spacing: ApprovalLayout.iconGap) {
        AppIconArt(side: ApprovalLayout.bannerIcon)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(state.title)
            .font(Typography.headline)
            .contentTransition(.opacity)
          Text(state.detail)
            .font(Typography.small)
            .foregroundStyle(Colors.secondaryLabel)
            .contentTransition(.opacity)
        }
        Spacer(minLength: 0)
        Button(state.stop) { send(.stop) }
          .buttonStyle(.capsule)
      }
      if let fix = state.fix {
        fixRow(fix)
          .transition(.opacity)
      }
      if let ask = state.ask {
        askRow(ask)
          .transition(.opacity)
      }
    }
    .padding(Spacing.m)
    .frame(width: ApprovalLayout.bannerWidth)
    .glassCard(radius: Radius.banner)
    // What the session may do changing, and a fix row coming, going or moving to its next step, come in one soft step
    // as the banner's height follows.
    .animation(Motion.strong(Motion.crossFade), value: state)
    .topOfWindow()
  }

  private func askRow(_ ask: BannerState.Ask) -> some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
        Image(systemName: "speaker.wave.2.fill")
          .font(.system(size: ControlLayout.warningSymbol))
          .foregroundStyle(Colors.secondaryLabel)
          .accessibilityHidden(true)
        Text(ask.line)
          .font(Typography.help)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
      }
      HStack(spacing: Spacing.s) {
        Spacer(minLength: 0)
        Button(ask.deny) { send(.hear(false, ask: ask.id)) }
          .buttonStyle(.capsule(.plain, .small))
        Button(ask.allow) { send(.hear(true, ask: ask.id)) }
          .buttonStyle(.capsule(.primary, .small))
      }
    }
    .padding(ApprovalLayout.fixPadding)
    .background(Colors.fillSoft, in: RoundedRectangle(cornerRadius: Radius.group))
    .overlay {
      RoundedRectangle(cornerRadius: Radius.group)
        .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
    }
    .accessibilityElement(children: .contain)
  }

  private func fixRow(_ fix: BannerState.Fix) -> some View {
    HStack(spacing: Spacing.s) {
      Image(systemName: "exclamationmark.triangle.fill")
        .font(.system(size: ControlLayout.warningSymbol))
        .foregroundStyle(Colors.waiting)
        .accessibilityHidden(true)
      Text(fix.line)
        .font(Typography.help)
        .foregroundStyle(Colors.secondaryLabel)
        .fixedSize(horizontal: false, vertical: true)
        .contentTransition(.opacity)
      Spacer(minLength: 0)
      if let action = fix.action {
        Button(action.title) { send(.fix(action.event)) }
          .buttonStyle(.capsule(fix.isPrimary ? .primary : .plain, .small))
      }
    }
    .padding(ApprovalLayout.fixPadding)
    .background(Colors.fillSoft, in: RoundedRectangle(cornerRadius: Radius.group))
    .overlay {
      RoundedRectangle(cornerRadius: Radius.group)
        .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
    }
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("A Mac connected, dark") {
    BannerView(state: PreviewStates.banner) { _ in }
      .padding()
      .preferredColorScheme(.dark)
  }

  #Preview("A Mac connected") {
    BannerView(state: PreviewStates.banner) { _ in }
      .padding()
  }

  #Preview("Asking to hear this Mac") {
    BannerView(state: PreviewStates.bannerAskingToHear) { _ in }
      .padding()
  }

  #Preview("Asking to hear this Mac, dark") {
    BannerView(state: PreviewStates.bannerAskingToHear) { _ in }
      .padding()
      .preferredColorScheme(.dark)
  }

  #Preview("No picture, and watching only") {
    VStack(spacing: Spacing.l) {
      BannerView(state: PreviewStates.bannerNoPicture) { _ in }
      BannerView(state: PreviewStates.bannerWatchingOnly) { _ in }
    }
    .padding()
  }

  #Preview("No picture, and watching only, dark") {
    VStack(spacing: Spacing.l) {
      BannerView(state: PreviewStates.bannerNoPicture) { _ in }
      BannerView(state: PreviewStates.bannerWatchingOnly) { _ in }
    }
    .padding()
    .preferredColorScheme(.dark)
  }
#endif
