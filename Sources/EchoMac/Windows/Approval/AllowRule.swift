import EchoLink
import Foundation

/// Where a request to use this Mac is answered, when a press on Allow counts, what it does, and how long is left to
/// answer: the rule ``AllowPress`` follows on the prompt and on the sheet that pairs an iPhone or iPad, and the banner
/// follows for its own question. Pure.
enum AllowRule {
  // Allow counts only once a question has been seen this long, so a click meant for what was under it, a moment
  // before it came up, never lets a Mac in.
  private static let settle = Duration.milliseconds(700)
  // The countdown's tick: a request that went within the last second of its time ran out.
  private static let lastSecond = Duration.seconds(1)

  /// The request the prompt shows: one with a code to compare. A device that scanned this Mac's code has none, and is
  /// answered where that code showed.
  ///
  /// - Parameter request: The Mac asking, if any.
  /// - Returns: The request, or nil when the prompt has nothing to show.
  static func prompted(_ request: PairingRequest?) -> PairingRequest? {
    request?.code == nil ? nil : request
  }

  /// The device that scanned this Mac's code and waits for Allow, which the sheet asks about: a request with no code
  /// to compare. One with a code is the prompt's.
  ///
  /// - Parameter request: The Mac asking, if any.
  /// - Returns: The request, or nil when the sheet has none to ask about.
  static func scanned(_ request: PairingRequest?) -> PairingRequest? {
    request?.code == nil ? request : nil
  }

  /// The time gone by since a moment, on the wall clock the prompt and the banner read.
  ///
  /// - Parameters:
  ///   - moment: When it began: a request's receipt for the prompt, a question's showing for the banner; nil when
  ///     nothing began.
  ///   - now: The time now.
  /// - Returns: The time since; no time when nothing began.
  static func elapsed(since moment: Date?, now: Date) -> Duration {
    Duration.seconds(now.timeIntervalSince(moment ?? now))
  }

  /// The time left to answer a request.
  ///
  /// - Parameter elapsed: The time since its countdown began: since this Mac received it, on the prompt; since it
  ///   showed, on the sheet.
  /// - Returns: The time left, below zero once it ran out.
  static func left(after elapsed: Duration) -> Duration {
    Admission.decisionWindow - elapsed
  }

  /// Whether a click on Allow counts: only for the request shown, once it has been up a moment.
  ///
  /// - Parameters:
  ///   - id: The id of the request Allow was clicked for.
  ///   - shown: The id of the request that came up last, if any.
  ///   - upFor: How long that request has been up.
  /// - Returns: Whether the click lets the Mac in.
  static func counts(id: String, shown: String?, upFor: Duration) -> Bool {
    shown == id && settled(upFor)
  }

  /// Whether a question has been up long enough for a click on Allow to count, so a click meant for what was under it
  /// never allows anything.
  ///
  /// - Parameter upFor: How long it has been up.
  /// - Returns: Whether a click counts.
  static func settled(_ upFor: Duration) -> Bool {
    upFor >= settle
  }

  /// Whether Allow needs macOS to confirm the owner first: unless the person pressed it with their own click or key,
  /// and made every choice beside it the same way.
  ///
  /// - Parameters:
  ///   - origin: Where the press on Allow came from.
  ///   - choicesByPerson: Whether every change to the choices beside Allow came from the person's own click or key.
  /// - Returns: Whether to ask macOS to confirm the owner before the Mac is let in.
  static func confirms(_ origin: PressOrigin, choicesByPerson: Bool) -> Bool {
    origin != .person || !choicesByPerson
  }

  /// Whether an Allow macOS confirmed still lets the Mac in once the owner answered: only while the same request asks,
  /// with the choices it was confirmed for.
  ///
  /// - Parameters:
  ///   - id: The id of the request Allow was pressed for.
  ///   - asking: The id of the request asking now, if any.
  ///   - choice: The prompt's choices now.
  ///   - confirmedFor: The prompt's choices when Allow was pressed.
  /// - Returns: Whether the Mac is let in.
  static func counts(id: String, asking: String?, choice: PromptChoice, confirmedFor: PromptChoice) -> Bool {
    asking == id && choice == confirmedFor
  }

  /// Whether a request that went ran out: unanswered here, and up until the last second of its time. One answered
  /// here, or withdrawn earlier by the Mac that asked, didn't.
  ///
  /// - Parameters:
  ///   - upFor: How long it showed.
  ///   - answered: Whether the person here allowed it or not.
  /// - Returns: Whether the prompt says it ran out.
  static func ranOut(upFor: Duration, answered: Bool) -> Bool {
    !answered && upFor >= Admission.decisionWindow - lastSecond
  }
}
