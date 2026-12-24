import SwiftUI

/// The prompt on the shared Mac, on glass near the top of its screen: the question whether to let a device in
/// (``ApprovalQuestion``). Once nobody answered in time, only what happened, taking no clicks.
public struct ApprovalView: View {
  let state: ApprovalState
  let send: (ApprovalEvent) -> Void

  /// Creates the prompt.
  public init(state: ApprovalState, send: @escaping (ApprovalEvent) -> Void) {
    self.state = state
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    ApprovalQuestion(state: state, send: send)
      .padding(EdgeInsets(top: Spacing.xxl, leading: Spacing.l, bottom: Spacing.xl, trailing: Spacing.l))
      .frame(width: ApprovalLayout.width)
      .glassCard(radius: Radius.prompt)
      .allowsHitTesting(!state.ranOut)
      .topOfWindow()
  }
}

#if DEBUG
  #Preview("A Mac asking, dark") {
    ApprovalView(state: PreviewStates.approval) { _ in }
      .padding()
      .preferredColorScheme(.dark)
  }

  #Preview("A Mac asking") {
    ApprovalView(state: PreviewStates.approval) { _ in }
      .padding()
  }

  #Preview("Sound turned on, which says what it gives away") {
    ApprovalView(state: PreviewStates.approvalHears) { _ in }
      .padding()
  }

  #Preview("Only to watch, so no Unlock") {
    ApprovalView(state: PreviewStates.approvalOnlyWatch) { _ in }
      .padding()
  }

  #Preview("Not remembered, so no Sound or Unlock") {
    ApprovalView(state: PreviewStates.approvalOnce) { _ in }
      .padding()
  }

  #Preview("Last ten seconds, dark") {
    ApprovalView(state: PreviewStates.approvalUrgent) { _ in }
      .padding()
      .preferredColorScheme(.dark)
  }

  #Preview("Last ten seconds") {
    ApprovalView(state: PreviewStates.approvalUrgent) { _ in }
      .padding()
  }

  #Preview("Ran out, dark") {
    ApprovalView(state: PreviewStates.approvalRanOut) { _ in }
      .padding()
      .preferredColorScheme(.dark)
  }

  #Preview("Ran out") {
    ApprovalView(state: PreviewStates.approvalRanOut) { _ in }
      .padding()
  }
#endif
