import SwiftUI

/// The sheet over Settings that pairs an iPhone or iPad: an iPhone and an iPad above the title, what to do with the
/// code, the code on its white tile, and the ways without a camera; then, once a device scanned the code, whether to
/// allow that device. Done is the default button while the code shows. While it asks, neither button is, so a Return
/// meant for something else allows nothing, and Esc doesn't allow.
struct PairCodeSheet: View {
  let state: PairCodeState
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var showsWays = false

  var body: some View {
    VStack(spacing: Spacing.m) {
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
    PairCodeCard(title: state.title, line: state.line)
    if let note = state.note {
      Label(note, systemImage: "exclamationmark.triangle.fill")
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .symbolRenderingMode(.multicolor)
        .fixedSize(horizontal: false, vertical: true)
    }
    tile
      .overlay {
        RoundedRectangle(cornerRadius: PairCodeLayout.shownRadius)
          .strokeBorder(Colors.groupStroke)
      }
      .padding(.vertical, Spacing.xs)
    if let action = state.action {
      Button(action.title) { send(action.event) }
        .buttonStyle(.capsule(.quiet, .small))
    }
    Button(state.cantScanTitle) { showsWays = true }
      .buttonStyle(.plain)
      .font(Typography.small)
      .foregroundStyle(Colors.acting)
      .popover(isPresented: $showsWays) {
        Text(state.cantScan)
          .font(Typography.small)
          .lineSpacing(Typography.captionLeading)
          .fixedSize(horizontal: false, vertical: true)
          .frame(width: PairCodeLayout.helpWidth)
          .padding(Spacing.l)
      }
    Button(state.done) { send(.closePairCode) }
      .buttonStyle(.capsule(.primary, .large, fills: true))
      .keyboardShortcut(.defaultAction)
      .padding(.top, Spacing.s)
      .background {
        EscapeKey(title: state.done) { send(.closePairCode) }
      }
  }

  @ViewBuilder private var tile: some View {
    switch state.tile {
    case .preparing:
      ProgressView()
        .controlSize(.small)
        .frame(width: PairCodeLayout.shown, height: PairCodeLayout.shown)
        .background(Colors.fillSoft, in: RoundedRectangle(cornerRadius: PairCodeLayout.shownRadius))
    case .code(let modules):
      QRCodeView(modules: modules, label: state.codeLabel, side: PairCodeLayout.shown)
        .id(modules)
        .transition(.opacity)
    case .empty:
      RoundedRectangle(cornerRadius: PairCodeLayout.shownRadius)
        .fill(Colors.fillSoft)
        .frame(width: PairCodeLayout.shown, height: PairCodeLayout.shown)
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder
  private func asking(_ request: PairAllowState) -> some View {
    Image(systemName: request.symbol)
      .font(.system(size: PairCodeLayout.askingGlyph, weight: .light))
      .foregroundStyle(.secondary)
      .accessibilityHidden(true)
      .padding(.top, Spacing.s)
    Text(request.title)
      .font(Typography.stateTitle)
    Text(request.message)
      .font(Typography.small)
      .foregroundStyle(.secondary)
      .lineSpacing(Typography.captionLeading)
      .fixedSize(horizontal: false, vertical: true)
    if let unlock = request.unlock {
      ExplainedToggle(title: unlock, detail: request.unlockDetail, isOn: request.unlocks) { send(.unlockScan($0)) }
        #if os(macOS)
          .toggleStyle(.checkbox)
        #endif
        .font(Typography.small)
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Colors.fillSoft, in: RoundedRectangle(cornerRadius: Radius.group))
        .padding(.vertical, Spacing.xs)
    }
    Text(request.countdown)
      .font(Typography.caption)
      .foregroundStyle(request.urgent ? AnyShapeStyle(Colors.waiting) : AnyShapeStyle(.tertiary))
      .monospacedDigit()
      .contentTransition(reduceMotion ? .opacity : .numericText(countsDown: true))
      .animation(Motion.numberChange, value: request.countdown)
    VStack(spacing: Spacing.s) {
      Button(request.allow) { send(.allowScan) }
        .buttonStyle(.capsule(.plain, .large, fills: true))
      Button(request.deny) { send(.denyScan) }
        .buttonStyle(.capsule(.plain, .large, fills: true))
        .keyboardShortcut(.cancelAction)
    }
    .padding(.top, Spacing.s)
  }
}

#if DEBUG
  #Preview("The code, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCode) { _ in }
        .background(Colors.window)
    }
  }

  #Preview("Tailscale off on this Mac, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCodeNoRoute) { _ in }
        .background(Colors.window)
    }
  }

  #Preview("A device scanned the code: Allow, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeSheet(state: PreviewStates.pairCodeAllow) { _ in }
        .background(Colors.window)
    }
  }

  #Preview("Before the code shows, stopped, and sharing off") {
    HStack(alignment: .top, spacing: 0) {
      PairCodeSheet(state: PreviewStates.pairCodePreparing) { _ in }
      PairCodeSheet(state: PreviewStates.pairCodeStopped) { _ in }
      PairCodeSheet(state: PreviewStates.pairCodeSharingOff) { _ in }
    }
    .background(Colors.window)
  }
#endif
