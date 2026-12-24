extension VisitShown {
  /// Whether this visit ends the introduction: the Mac let this device in, and there is its picture or a message that
  /// isn't still connecting, as of a locked Mac. Never while connecting, comparing a code or waiting for Allow.
  package var endsIntroduction: Bool {
    letIn && (onStage || chrome.message.map { !$0.isBusy } ?? false)
  }
}
