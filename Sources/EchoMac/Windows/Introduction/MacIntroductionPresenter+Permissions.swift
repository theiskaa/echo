import EchoFront
import EchoUI

/// The introduction's page of permissions on the Mac: one list, done in order, with the main button doing what the
/// first one still off needs.
extension MacIntroductionPresenter {
  /// The page.
  ///
  /// - Parameters:
  ///   - facts: What the introduction alone draws from.
  ///   - window: What the main window draws from.
  /// - Returns: What it draws.
  static func allow(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    let needed = Permission.guideOrder.filter(Permission.needed(sharing: facts.shares).contains)
    let left = needed.filter { window.permissions[$0] != true }
    let problem = SettingsPresenter.shareProblem(facts.problem, reopening: window.reopening)
    return MacIntroductionState(
      frame: IntroductionPresenter.page(
        .allow,
        title: facts.shares ? MacIntroductionWords.allowTitle : MacIntroductionWords.shortcutsTitle,
        line: line(left: left.count, shares: facts.shares),
        note: problem == nil ? note(facts, isReady: left.isEmpty) : nil,
        main: main(for: left.first, facts, in: window),
        quiet: left.isEmpty ? nil : IntroductionPresenter.onward(IntroductionWords.notNow, ready: false)
      ),
      body: .permissions(needed.map { state(of: $0, isPresent: $0 == left.first, facts, in: window) }),
      problem: problem
    )
  }

  // A shared Mac needs two, and one that only sees others one.
  private static func line(left: Int, shares: Bool) -> String {
    switch left {
    case 0: shares ? MacIntroductionWords.bothOn : MacIntroductionWords.shortcutsOn
    case 1: shares ? MacIntroductionWords.oneToGo : MacIntroductionWords.shortcutsLine
    default: MacIntroductionWords.allowLine
    }
  }

  private static func note(_ facts: MacIntroductionFacts, isReady: Bool) -> String? {
    guard facts.shares else {
      return isReady ? nil : MacIntroductionWords.laterInSettings
    }
    return facts.isBack ? MacIntroductionWords.isBack : MacIntroductionWords.whileLocked
  }

  // What the permission to do now needs, never by Return, as it opens System Settings or closes Echo; Continue once
  // none is left; and nothing while Echo reopens. Reopen comes only once the permission was asked for on this page:
  // Settings remembers one asked for long ago, and with Reopen alone the person couldn't ask again.
  private static func main(
    for present: Permission?,
    _ facts: MacIntroductionFacts,
    in window: MainFacts
  ) -> IntroductionButton? {
    guard let present else {
      return IntroductionPresenter.onward(IntroductionWords.next, ready: true)
    }
    let status = row(present, facts, in: window).status
    let (title, event): (String, SettingsEvent)
    switch status {
    case .reopening:
      return nil
    case .reopen(let reopen, _) where facts.asked.contains(present):
      (title, event) = (reopen, .reopen)
    case .on, .allow, .reopen:
      (title, event) = (present.ask(on: facts.macOS), .allow(present.rawValue))
    }
    return IntroductionButton(title: title, event: .introduction(.settings(event)), isProminent: true)
  }

  // Its line says what it is for, and once asked for what Echo waits for.
  private static func state(
    of permission: Permission,
    isPresent: Bool,
    _ facts: MacIntroductionFacts,
    in window: MainFacts
  ) -> MacPermissionState {
    let row = row(permission, facts, in: window)
    let (standing, waiting): (MacPermissionState.Standing, String?) =
      switch row.status {
      case .on: (.on(MacIntroductionWords.allowed), nil)
      case _ where !isPresent: (.next(MacIntroductionWords.nextUp), nil)
      case .reopening(let reopening): (.asked, reopening)
      case _ where facts.asked.contains(permission): (.asked, MacIntroductionWords.waiting)
      case .allow, .reopen: (.present, nil)
      }
    let reason =
      permission == .screenRecording ? MacIntroductionWords.othersSee : permission.reason(sharing: facts.shares)
    return MacPermissionState(
      id: row.id,
      symbol: row.symbol,
      title: row.title,
      detail: waiting ?? reason,
      standing: standing
    )
  }

  // The permission as Settings has it.
  private static func row(
    _ permission: Permission,
    _ facts: MacIntroductionFacts,
    in window: MainFacts
  ) -> PermissionRowState {
    SettingsPresenter.row(
      permission,
      on: window.permissions[permission] == true,
      asked: window.asked.contains(permission),
      reopening: window.reopening,
      macOS: facts.macOS
    )
  }
}
