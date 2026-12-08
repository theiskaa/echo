/// The one question a pairing asks here, whether both codes match: asked once at a time, answered once, and withdrawn
/// with a no as its pairing ends, so a click after the other, as They Match after They Don't Match, does nothing.
@MainActor
package final class CodeQuestion {
  private var open: CheckedContinuation<Bool, Never>?
  // Counts each question, so a pairing ending withdraws its own and never a later one.
  private var asked = 0

  /// A question not yet asked.
  package init() {}

  /// Asks, withdrawing any question still open, and waits for the answer; no, if the pairing ends first.
  ///
  /// - Returns: Whether the person said the codes match.
  package func ask() async -> Bool {
    answer(false)
    asked += 1
    let question = asked
    return await withTaskCancellationHandler {
      await withCheckedContinuation { open = $0 }
    } onCancel: {
      // Unstructured: cancellation arrives off the main actor.
      Task { @MainActor in
        if self.asked == question {
          self.answer(false)
        }
      }
    }
  }

  /// Answers the question open, if one is.
  ///
  /// - Parameter matched: Whether the codes match.
  /// - Returns: Whether a question was open to answer.
  @discardableResult
  package func answer(_ matched: Bool) -> Bool {
    guard let open else {
      return false
    }
    self.open = nil
    open.resume(returning: matched)
    return true
  }
}
