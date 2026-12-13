import EchoLink

/// The one question a pairing asks here, whether both codes match: asked once at a time, answered once, and withdrawn
/// with a no as its pairing ends, so a click after the other, as They Match after They Don't Match, does nothing. The
/// code shows a moment before its question is asked, so a yes said for that code meanwhile answers the question as it
/// comes.
@MainActor
final class CodeQuestion {
  private var open: (code: PairingCode, answer: CheckedContinuation<Bool, Never>)?
  // A yes said for a code shown before its question was asked.
  private var early: PairingCode?
  // Counts each question, so a pairing ending withdraws its own and never a later one.
  private var asked = 0

  /// A question not yet asked.
  init() {}

  /// Asks about `code`, withdrawing any question still open, and waits for the answer: yes at once when the person
  /// already said yes to that code; no, if the pairing ends first.
  ///
  /// - Parameter code: The code shown.
  /// - Returns: Whether the person said the codes match.
  func ask(_ code: PairingCode) async -> Bool {
    let agreed = early == code
    answer(false)
    asked += 1
    let question = asked
    guard !agreed else {
      return true
    }
    return await withTaskCancellationHandler {
      await withCheckedContinuation { open = (code, $0) }
    } onCancel: {
      // Unstructured: cancellation arrives off the main actor.
      Task { @MainActor in
        if self.asked == question {
          self.answer(false)
        }
      }
    }
  }

  /// The person said `code` matches: the question open about it is answered yes, or, before it is asked, the yes waits
  /// for it.
  ///
  /// - Parameter code: The code shown as they said so.
  func agree(to code: PairingCode) {
    guard open?.code == code else {
      early = code
      return
    }
    answer(true)
  }

  /// Answers the question open, if one is; a no also forgets a yes said before its question.
  ///
  /// - Parameter matched: Whether the codes match.
  /// - Returns: Whether a question was open to answer.
  @discardableResult
  func answer(_ matched: Bool) -> Bool {
    if !matched {
      early = nil
    }
    guard let open else {
      return false
    }
    self.open = nil
    open.answer.resume(returning: matched)
    return true
  }
}
