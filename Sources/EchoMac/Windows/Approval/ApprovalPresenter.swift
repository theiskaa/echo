import EchoFront
import EchoHost
import EchoLink
import EchoUI
import EchoWire
import Foundation

/// The question whether a device may use this Mac, from the shared Mac's state: on the prompt, with a code to compare,
/// and on the sheet whose code the device scanned.
enum ApprovalPresenter {
  // The countdown turns orange for its last ten seconds: still time to compare six digits and answer, and a warning
  // that the question is about to go.
  static let urgentFrom = Duration.seconds(10)

  /// The prompt, while a device whose code is compared is asking.
  ///
  /// - Parameters:
  ///   - request: The device asking.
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
    let name = shown(request.name)
    return ApprovalState(
      symbol: symbol(of: request),
      title: ApprovalWords.title(name),
      message: ApprovalWords.message,
      code: request.code.map { ApprovalState.Code(label: ApprovalWords.codeLabel(name), digits: $0.grouped) },
      control: SwitchRowState(
        title: ApprovalWords.control,
        detail: nil,
        isOn: choice.control,
        symbol: controlSymbol
      ),
      remember: SwitchRowState(
        title: ApprovalWords.remember,
        detail: nil,
        isOn: choice.remember,
        symbol: rememberSymbol
      ),
      hear: hear(choice),
      unlock: unlock(choice),
      note: note(choice),
      deny: ApprovalWords.deny,
      allow: ApprovalWords.allow,
      countdown: countdown.text,
      urgent: countdown.urgent
    )
  }

  /// The question on the sheet that pairs an iPhone or iPad, once a device scanned its code: that device may what new
  /// devices may and is always remembered, so only Sound is asked, and Unlock where it may control this Mac.
  ///
  /// - Parameters:
  ///   - scan: The device that scanned the code.
  ///   - choice: The person's choices so far.
  ///   - left: The time left to answer.
  ///   - locale: How the time left is written.
  /// - Returns: What the sheet draws.
  static func scanned(
    _ scan: PairingRequest,
    choice: PromptChoice,
    left: Duration,
    locale: Locale = .current
  ) -> ApprovalState {
    let countdown = countdown(left: left, locale: locale)
    return ApprovalState(
      symbol: symbol(of: scan),
      title: ApprovalWords.title(shown(scan.name)),
      message: ApprovalWords.scanned(scan.device),
      hear: hear(choice),
      unlock: choice.offersUnlock ? unlock(choice) : nil,
      note: choice.offersUnlock ? ApprovalWords.changeLater : ApprovalWords.changeThisLater,
      deny: ApprovalWords.deny,
      allow: ApprovalWords.allow,
      countdown: countdown.text,
      urgent: countdown.urgent
    )
  }

  // Off, and can't be turned on, while the device won't be remembered. What it gives away is said once it is on.
  private static func hear(_ choice: PromptChoice) -> SwitchRowState {
    SwitchRowState(
      title: ApprovalWords.hear,
      detail: choice.hears ? ApprovalWords.hearDetail : nil,
      isOn: choice.hears,
      symbol: SettingsRowSymbols.sound,
      isEnabled: choice.offersHear
    )
  }

  // Off, and can't be turned on, while the device won't be remembered or may only watch. What it gives away is said
  // once it is on.
  private static func unlock(_ choice: PromptChoice) -> SwitchRowState {
    SwitchRowState(
      title: ApprovalWords.unlock,
      detail: choice.unlocks ? ApprovalWords.unlockDetail : nil,
      isOn: choice.unlocks,
      symbol: SettingsRowSymbols.unlock,
      isEnabled: choice.offersUnlock
    )
  }

  // Why a switch can't be turned on, naming what turns it on: Remember for Sound, and for Unlock where the device may
  // control this Mac; then control for Unlock. With both offered, where they are changed later.
  private static func note(_ choice: PromptChoice) -> String {
    if !choice.offersHear {
      return choice.control ? ApprovalWords.needsRemember : ApprovalWords.needsRememberToHear
    }
    return choice.offersUnlock ? ApprovalWords.changeSomeLater : ApprovalWords.unlockNeedsControl
  }

  private static func symbol(of request: PairingRequest) -> String {
    MacIcon.shown(request.device, named: request.name)
      .symbol
  }

  private static let controlSymbol = "cursorarrow"
  private static let rememberSymbol = "bookmark"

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
  /// - Parameter request: The device that asked.
  /// - Returns: What the prompt draws.
  static func ranOut(_ request: PairingRequest) -> ApprovalState {
    var state = placeholder
    state.symbol = symbol(of: request)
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
    symbol: "",
    title: "",
    message: "",
    hear: SwitchRowState(title: "", detail: nil, isOn: false),
    unlock: nil,
    note: "",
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
