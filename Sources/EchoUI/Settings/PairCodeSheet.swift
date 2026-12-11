import SwiftUI

/// The sheet over Settings that pairs an iPhone or iPad: the code to scan on its white tile, what to do with it, and
/// the ways without a camera; then, once a device scanned the code, whether to allow that device. Done is the default
/// button while the code shows. While it asks, neither button is, so a Return meant for something else allows
/// nothing, and Esc doesn't allow.
struct PairCodeSheet: View {
  let state: PairCodeState
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: Spacing.l) {
      if let request = state.request {
        asking(request)
      } else {
        showing
      }
    }
    .multilineTextAlignment(.center)
    .padding(Spacing.xxl)
    .frame(width: PairCodeLayout.width)
    .animation(codeChange, value: state.tile)
  }

  // A new code takes the old one's place in a soft cross-fade; with Reduce Motion it only swaps, and a code that
  // goes, goes at once.
  private var codeChange: Animation? {
    reduceMotion || !state.codeFades ? nil : Motion.strong(Motion.crossFade)
  }

  @ViewBuilder private var showing: some View {
    Text(state.title)
      .font(Typography.headline)
    tile
    Text(state.line)
      .font(Typography.small)
      .lineSpacing(Typography.captionLeading)
      .fixedSize(horizontal: false, vertical: true)
    if let note = state.note {
      Label(note, systemImage: "exclamationmark.triangle.fill")
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .symbolRenderingMode(.multicolor)
        .fixedSize(horizontal: false, vertical: true)
    }
    if let action = state.action {
      Button(action.title) { send(action.event) }
        .buttonStyle(.capsule(.quiet, .small))
    }
    Text(state.cantScan)
      .font(Typography.caption)
      .lineSpacing(Typography.captionLeading)
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
    Button(state.done) { send(.closePairCode) }
      .buttonStyle(.capsule(.primary, .large, fills: true))
      .keyboardShortcut(.defaultAction)
      .padding(.top, Spacing.xs)
      .background {
        EscapeKey(title: state.done) { send(.closePairCode) }
      }
  }

  @ViewBuilder private var tile: some View {
    switch state.tile {
    case .preparing:
      ProgressView()
        .controlSize(.small)
        .frame(width: PairCodeLayout.tile, height: PairCodeLayout.tile)
        .background(Palette.fillSoft, in: RoundedRectangle(cornerRadius: PairCodeLayout.tileRadius))
    case .code(let modules):
      QRCodeView(modules: modules, label: state.codeLabel)
        .id(modules)
        .transition(.opacity)
    case .empty:
      RoundedRectangle(cornerRadius: PairCodeLayout.tileRadius)
        .fill(Palette.fillSoft)
        .frame(width: PairCodeLayout.tile, height: PairCodeLayout.tile)
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder
  private func asking(_ request: PairAllowState) -> some View {
    AppIconArt(side: ApprovalLayout.icon)
    Text(request.title)
      .font(Typography.headline)
    Text(request.message)
      .font(Typography.small)
      .lineSpacing(Typography.captionLeading)
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
    HStack(spacing: Spacing.s) {
      Button(request.deny) { send(.denyScan) }
        .buttonStyle(.capsule(.plain, .large, fills: true))
        .keyboardShortcut(.cancelAction)
      Button(request.allow) { send(.allowScan) }
        .buttonStyle(.capsule(.plain, .large, fills: true))
    }
    .padding(.top, PairCodeLayout.buttonGap)
    Text(request.countdown)
      .font(Typography.caption)
      .foregroundStyle(request.urgent ? AnyShapeStyle(Palette.waiting) : AnyShapeStyle(.tertiary))
      .monospacedDigit()
      .contentTransition(reduceMotion ? .opacity : .numericText(countsDown: true))
      .animation(Motion.numberChange, value: request.countdown)
  }
}

#if DEBUG
  #Preview("The code, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCode) { _ in }
        .background(Palette.window)
    }
  }

  #Preview("Tailscale off on this Mac, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCodeNoRoute) { _ in }
        .background(Palette.window)
    }
  }

  #Preview("A device scanned the code: Allow, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCodeAllow) { _ in }
        .background(Palette.window)
    }
  }

  #Preview("Before the code shows, stopped, and sharing off") {
    HStack(alignment: .top, spacing: 0) {
      PairCodeSheet(state: PreviewStates.pairCodePreparing) { _ in }
      PairCodeSheet(state: PreviewStates.pairCodeStopped) { _ in }
      PairCodeSheet(state: PreviewStates.pairCodeSharingOff) { _ in }
    }
    .background(Palette.window)
  }
#endif
