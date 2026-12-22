import SwiftUI

/// The question whether to let a device use this Mac, drawn the same on the prompt and on the sheet whose code it
/// scanned: the device, what it did, the code to compare if there is one, what it may do, and the answer. A switch says
/// what it gives away once it is on. Esc doesn't allow, and Return does nothing, so one meant for something else never
/// lets a device in. Once nobody answered in time, only what happened.
struct ApprovalQuestion: View {
  let state: ApprovalState
  let send: (ApprovalEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: 0) {
      // An outline, as the devices over the sheet's code are.
      Image(systemName: state.symbol)
        .symbolRenderingMode(.monochrome)
        .font(.system(size: ApprovalLayout.glyph, weight: .light))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      Text(state.title)
        .font(Typography.stateTitle)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
        .padding(.top, Spacing.m)
      Text(state.message)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .lineSpacing(Typography.captionLeading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, ApprovalLayout.messageGap)
        .padding(.horizontal, Spacing.s)
      if !state.ranOut {
        asking
      }
    }
    .multilineTextAlignment(.center)
  }

  @ViewBuilder private var asking: some View {
    if let code = state.code {
      codeToCompare(code)
        .padding(.top, Spacing.l)
    }
    choices
      .padding(.top, state.code == nil ? Spacing.l : Spacing.m)
    Text(state.note)
      .font(Typography.caption)
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
      .padding(.top, Spacing.m)
    HStack(spacing: Spacing.s) {
      Button(state.deny) { send(.deny) }
        .buttonStyle(.capsule(.plain, .large, fills: true))
        .keyboardShortcut(.cancelAction)
      Button(state.allow) { send(.allow) }
        .buttonStyle(.capsule(.primary, .large, fills: true))
    }
    .padding(.top, Spacing.l)
    Text(state.countdown)
      .font(Typography.caption)
      .foregroundStyle(state.urgent ? AnyShapeStyle(Colors.waiting) : AnyShapeStyle(.secondary))
      .monospacedDigit()
      .contentTransition(countdownChange)
      // Each second rolls down, and the last ten turn orange as they begin.
      .animation(Motion.numberChange, value: state.countdown)
      .padding(.top, Spacing.m)
  }

  private func codeToCompare(_ code: ApprovalState.Code) -> some View {
    VStack(spacing: Spacing.xs) {
      Text(code.label)
        .font(Typography.caption)
        .foregroundStyle(.secondary)
      Text(code.digits)
        .font(Typography.promptCode)
        .tracking(Typography.promptCodeSize * Typography.codeSpacing)
        .padding(.leading, Typography.promptCodeSize * Typography.codeSpacing)
        .textSelection(.enabled)
    }
    .padding(Spacing.m)
    .frame(maxWidth: .infinity)
    .background(Colors.fillSoft, in: RoundedRectangle(cornerRadius: Radius.group))
  }

  private var choices: some View {
    FormGroup(look: .card, rowsLead: .symbol) {
      if let control = state.control {
        SwitchRow(row: control) { send(.letControl($0)) }
      }
      if let remember = state.remember {
        SwitchRow(row: remember) { send(.remember($0)) }
      }
      SwitchRow(row: state.hear) { send(.letHear($0)) }
      if let unlock = state.unlock {
        SwitchRow(row: unlock) { send(.letUnlock($0)) }
      }
    }
  }

  // The countdown's digits roll down; with Reduce Motion they cross-fade.
  private var countdownChange: ContentTransition {
    reduceMotion ? .opacity : .numericText(countsDown: true)
  }
}

#if DEBUG
  #Preview("A Mac with a code, an iPhone that scanned one, and one that will only watch") {
    LightAndDark(alignment: .top) {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ApprovalQuestion(state: PreviewStates.approval) { _ in }
        ApprovalQuestion(state: PreviewStates.approvalScanned) { _ in }
        ApprovalQuestion(state: PreviewStates.approvalScannedOnlyWatch) { _ in }
      }
      .frame(width: ApprovalLayout.width * 3)
      .padding(Spacing.xl)
      .background(Colors.window)
    }
  }
#endif
