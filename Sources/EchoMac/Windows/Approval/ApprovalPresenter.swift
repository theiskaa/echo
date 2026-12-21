import EchoFront
import EchoHost
import EchoLink
import EchoUI
import EchoWire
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
    let name = Self.shown(request.name)
    return ApprovalState(
      title: ApprovalWords.title(name),
      message: ApprovalWords.message,
      codeLabel: ApprovalWords.codeLabel(name),
      code: request.code?.grouped ?? "",
      control: SwitchRowState(
        title: ApprovalWords.control,
        detail: nil,
        isOn: choice.control,
        symbol: Self.controlSymbol
      ),
      remember: SwitchRowState(
        title: ApprovalWords.remember(name, device: request.device),
        detail: nil,
        isOn: choice.remember,
        symbol: Self.rememberSymbol
      ),
      hear: hear(choice),
      unlock: unlock(choice),
      choicesNote: choicesNote(choice, name: name, device: request.device),
      deny: ApprovalWords.deny,
      allow: ApprovalWords.allow,
      countdown: countdown.text,
      urgent: countdown.urgent
    )
  }

  /// "Let it hear this Mac", as the prompt and the sheet that pairs an iPhone or iPad both show it: off, and can't be
  /// turned on, while the device won't be remembered.
  ///
  /// - Parameter choice: The person's choices so far.
  /// - Returns: The switch.
  static func hear(_ choice: PromptChoice) -> SwitchRowState {
    SwitchRowState(
      title: ApprovalWords.hear,
      detail: ApprovalWords.hearDetail,
      isOn: choice.hears,
      symbol: hearSymbol,
      isEnabled: choice.offersHear
    )
  }

  /// "Let it unlock this Mac", as the prompt and the sheet that pairs an iPhone or iPad both show it: off, and can't be
  /// turned on, while the device won't be remembered or may only watch.
  ///
  /// - Parameter choice: The person's choices so far.
  /// - Returns: The switch.
  static func unlock(_ choice: PromptChoice) -> SwitchRowState {
    SwitchRowState(
      title: ApprovalWords.unlock,
      detail: ApprovalWords.unlockDetail,
      isOn: choice.unlocks,
      symbol: unlockSymbol,
      isEnabled: choice.offersUnlock
    )
  }

  // Why a switch can't be turned on, naming what turns it on: Remember for Sound and Unlock, control for Unlock.
  private static func choicesNote(_ choice: PromptChoice, name: String, device: ViewerKind) -> String? {
    if !choice.offersHear {
      return ApprovalWords.needsRemember(name, device: device)
    }
    return choice.offersUnlock ? nil : ApprovalWords.unlockNeedsControl
  }

  private static let controlSymbol = "cursorarrow"
  private static let rememberSymbol = "bookmark"
  private static let hearSymbol = "speaker.wave.2"
  private static let unlockSymbol = "lock.open"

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

  /// What macOS's confirmation says Echo is trying to do, naming Sound and Unlock where they were chosen, so the owner
  /// confirms those too.
  ///
  /// - Parameters:
  ///   - request: The Mac asking.
  ///   - choice: The choices Allow was pressed with.
  /// - Returns: The end of the sentence "Echo is trying to …".
  static func confirmation(_ request: PairingRequest, choice: PromptChoice = PromptChoice()) -> String {
    let name = Self.shown(request.name)
    return switch (choice.hears, choice.unlocks) {
    case (true, true): ApprovalWords.confirmWithAll(name)
    case (true, false): ApprovalWords.confirmWithHearing(name)
    case (false, true): ApprovalWords.confirmWithUnlock(name)
    case (false, false): ApprovalWords.confirm(name)
    }
  }

  /// A prompt with nothing in it, before the first request.
  static let placeholder = ApprovalState(
    title: "",
    message: "",
    codeLabel: "",
    code: "",
    control: SwitchRowState(title: "", detail: nil, isOn: true),
    remember: SwitchRowState(title: "", detail: nil, isOn: true),
    hear: SwitchRowState(title: "", detail: nil, isOn: false),
    unlock: SwitchRowState(title: "", detail: nil, isOn: false),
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
