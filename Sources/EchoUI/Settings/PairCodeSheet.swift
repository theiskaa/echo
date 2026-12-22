import SwiftUI

/// The sheet over Settings that pairs an iPhone or iPad: an iPhone and an iPad above the title, what to do with the
/// code, the code on its white tile, the ways without a camera, and Close; then, once a device scanned the code,
/// whether to allow that device. While a code shows, no button is filled, as the next step is on the other device; with
/// none, the step that brings one back is, and it is Return's. The question is the prompt's own
/// (``ApprovalQuestion``), where Return allows nothing.
struct PairCodeSheet: View {
  let state: PairCodeState
  let send: (SettingsEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var showsWays = false

  var body: some View {
    VStack(spacing: Spacing.m) {
      if let request = state.request {
        ApprovalQuestion(state: request) { send(.answerScan($0)) }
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
    VStack(spacing: Spacing.s) {
      if let action = state.action {
        Button(action.title) { send(action.event) }
          .buttonStyle(.capsule(.primary, .large, fills: true))
          .keyboardShortcut(.defaultAction)
      } else {
        ways
      }
      Button(state.close) { send(.closePairCode) }
        .buttonStyle(.capsule(.quiet, .large, fills: true))
        .keyboardShortcut(.cancelAction)
    }
  }

  // As tall as the button that takes its place, as the words beside each such button take one line, so Close stays
  // where it is: a second click on that button never closes the sheet.
  private var ways: some View {
    Button(state.cantScanTitle) { showsWays = true }
      .buttonStyle(.plain)
      .font(Typography.small)
      .foregroundStyle(Colors.acting)
      .frame(height: ControlLayout.largeButton)
      .popover(isPresented: $showsWays) {
        Text(state.cantScan)
          .font(Typography.small)
          .lineSpacing(Typography.captionLeading)
          .fixedSize(horizontal: false, vertical: true)
          .frame(width: PairCodeLayout.helpWidth)
          .padding(Spacing.l)
      }
  }

  @ViewBuilder private var tile: some View {
    switch state.tile {
    case .preparing:
      QRCodeGhost(isComing: true)
    case .code(let modules):
      QRCodeView(modules: modules, label: state.codeLabel, side: PairCodeLayout.shown)
        .id(modules)
        .transition(.opacity)
    case .empty:
      QRCodeGhost()
    }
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
