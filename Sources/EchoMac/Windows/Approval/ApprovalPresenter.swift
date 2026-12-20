import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Foundation

/// The prompt's state, from the shared Mac's.
enum ApprovalPresenter {
  // The countdown turns orange for its last ten seconds: still time to compare six digits and answer, and a warning
  // that the prompt is about to go.
  static let urgentFrom = Duration.seconds(10)

  /// The prompt, while a Mac is asking.
  ///
  /// - Parameters:
  ///   - request: The Mac asking.
  ///   - choice: The person's choices so far.
  ///   - left: The time left to answer.
  ///   - locale: How the time left is written.
  /// - Returns: What the prompt draws.
  static func prompt(
    _ request: PairingRequest,
    choice: PromptChoice,
    left: Duration,
    locale: Locale = .current
  ) -> ApprovalState {
    let countdown = countdown(left: left, locale: locale)
    return ApprovalState(
      title: ApprovalWords.title(Self.shown(request.name)),
      message: ApprovalWords.message,
      codeLabel: ApprovalWords.codeLabel(Self.shown(request.name)),
      code: request.code?.grouped ?? "",
      control: ApprovalWords.control,
      controls: choice.control,
      remember: ApprovalWords.remember(Self.shown(request.name), device: request.device),
      remembers: choice.remember,
      unlock: choice.offersUnlock ? ApprovalWords.unlock : nil,
      unlockDetail: ApprovalWords.unlockDetail,
      unlocks: choice.unlock,
      deny: ApprovalWords.deny,
      allow: ApprovalWords.allow,
      countdown: countdown.text,
      urgent: countdown.urgent
    )
  }

  /// The time left to answer a request, as the prompt and the sheet that pairs an iPhone or iPad both say it.
  ///
  /// - Parameters:
  ///   - left: The time left.
  ///   - locale: How it is written.
  /// - Returns: The sentence, and whether the time is nearly up.
  static func countdown(left: Duration, locale: Locale = .current) -> (text: String, urgent: Bool) {
    // Whole seconds, as the countdown shows them, so it turns orange as it reads 0:10.
    let seconds = max(left, .zero) / .seconds(1)
    let remaining = Duration.seconds(seconds.rounded())
    let style = Duration.TimeFormatStyle(pattern: .minuteSecond(padMinuteToLength: 1))
      .locale(locale)
    return (ApprovalWords.countdown(remaining.formatted(style)), remaining <= urgentFrom)
  }

  /// The prompt held a moment after nobody answered in time: what happened, with nothing to press.
  ///
  /// - Parameter request: The Mac that asked.
  /// - Returns: What the prompt draws.
  static func ranOut(_ request: PairingRequest) -> ApprovalState {
    var state = placeholder
    state.title = ApprovalWords.noAnswerInTime
    state.message = ApprovalWords.wasntLetIn(Self.shown(request.name))
    state.ranOut = true
    return state
  }

  /// What macOS's confirmation says Echo is trying to do, naming Unlock where it was chosen, so the owner confirms that
  /// too.
  ///
  /// - Parameters:
  ///   - request: The Mac asking.
  ///   - unlocks: Whether it will be let unlock this Mac.
  /// - Returns: The end of the sentence "Echo is trying to …".
  static func confirmation(_ request: PairingRequest, unlocks: Bool = false) -> String {
    let name = Self.shown(request.name)
    return unlocks ? ApprovalWords.confirmWithUnlock(name) : ApprovalWords.confirm(name)
  }

  /// A prompt with nothing in it, before the first request.
  static let placeholder = ApprovalState(
    title: "",
    message: "",
    codeLabel: "",
    code: "",
    control: "",
    controls: true,
    remember: "",
    remembers: true,
    deny: "",
    allow: "",
    countdown: ""
  )

  // A name the asking Mac chose, cut to what a prompt can show, so it can't push the code or the choices away: as long
  // as a name chosen in Echo may be, so one never shows cut.
  private static let longestName = MacName.longest

  static func shown(_ name: String) -> String {
    name.count > longestName ? String(name.prefix(longestName)) + "…" : name
  }
}
