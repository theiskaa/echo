import EchoFront
import EchoUI

/// The introduction's page of permissions on the Mac: one list, done in order unless the person asks for a later one
/// first, with the main button doing what the present one needs.
extension MacIntroductionPresenter {
  /// The page.
  ///
  /// - Parameters:
  ///   - facts: What the introduction alone draws from.
  ///   - window: What the main window draws from.
  /// - Returns: What it draws.
  static func allow(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    let needed = Permission.guideOrder.filter(Permission.needed(sharing: facts.shares).contains)
    let left = needed.filter { !row($0, facts, in: window).isOn }
    let present = facts.asked.present(of: left)
    let problem = SettingsPresenter.shareProblem(facts.problem, reopening: window.reopening)
    return MacIntroductionState(
      frame: IntroductionPresenter.page(
        .allow,
        title: facts.shares ? MacIntroductionWords.allowTitle : MacIntroductionWords.shortcutsTitle,
        line: line(left: left.count, facts),
        note: problem == nil ? note(facts, isReady: left.isEmpty) : nil,
        main: main(for: present, facts, in: window),
        quiet: left.isEmpty ? nil : IntroductionPresenter.onward(IntroductionWords.notNow, ready: false)
      ),
      body: .permissions(
        needed.map { state(of: $0, turn: turn(of: $0, around: present, in: needed), facts, in: window) }
      ),
      problem: problem
    )
  }

  // A shared Mac needs two, and one that only sees others one. With both on, devices can use it only once sharing runs.
  private static func line(left: Int, _ facts: MacIntroductionFacts) -> String {
    let words = MacIntroductionWords.self
    return switch left {
    case 0 where facts.shares: isHeld(facts) || facts.sharingWaits ? words.bothOnAlone : words.bothOn
    case 0: words.shortcutsOn
    case 1: facts.shares ? words.oneToGo : words.shortcutsLine
    default: words.allowLine
    }
  }

  private static func note(_ facts: MacIntroductionFacts, isReady: Bool) -> String? {
    guard facts.shares else {
      return isReady ? nil : MacIntroductionWords.laterInSettings
    }
    return facts.isBack ? MacIntroductionWords.isBack : MacIntroductionWords.whileLocked
  }

  // What the permission to do now needs, never by Return, as it opens System Settings or closes Echo; Continue once
  // none is left; and nothing while Echo reopens. Reopen comes for one that is on and refused, which needs nothing
  // else, and else only once the permission was asked for on this page: Settings remembers one asked for long ago, and
  // with Reopen alone the person couldn't ask again.
  private static func main(
    for present: Permission?,
    _ facts: MacIntroductionFacts,
    in window: MainFacts
  ) -> IntroductionButton? {
    guard let present else {
      return IntroductionPresenter.onward(IntroductionWords.next, ready: !isHeld(facts))
    }
    let status = row(present, facts, in: window).status
    let action: RowAction? =
      switch status {
      case .reopen(let reopen, let allow) where allow == nil || facts.asked.waiting.contains(present):
        RowAction(title: reopen, event: .reopen)
      case .on, .allow, .reopen, .reopening:
        ask(for: present, status, facts)
      }
    return action.map { action in
      IntroductionButton(title: action.title, event: .introduction(.settings(action.event)), isProminent: true)
    }
  }

  // What asks for a permission, on the main button and on its own row: nothing once it is on, refused or not, or while
  // Echo reopens.
  private static func ask(
    for permission: Permission,
    _ status: PermissionRowState.Status,
    _ facts: MacIntroductionFacts
  ) -> RowAction? {
    switch status {
    case .on, .reopening, .reopen(_, allow: nil): nil
    case .allow, .reopen: RowAction(title: permission.ask(on: facts.macOS), event: .allow(permission.rawValue))
    }
  }

  // Where a permission stands to the one the page is on.
  private enum Turn {
    case passed
    case present
    case next
  }

  private static func turn(of permission: Permission, around present: Permission?, in needed: [Permission]) -> Turn {
    guard permission != present else {
      return .present
    }
    let before = needed.prefix { $0 != present }
    return before.contains(permission) ? .passed : .next
  }

  private static func state(
    of permission: Permission,
    turn: Turn,
    _ facts: MacIntroductionFacts,
    in window: MainFacts
  ) -> MacPermissionState {
    let row = row(permission, facts, in: window)
    let isAsked = facts.asked.waiting.contains(permission)
    let othersSee = row.isOn ? MacIntroductionWords.othersSeeNow : MacIntroductionWords.othersSee
    let reason = permission == .screenRecording ? othersSee : permission.reason(sharing: facts.shares)
    let standing: MacPermissionState.Standing =
      switch (row.status, turn) {
      case (.on, _): .on(MacIntroductionWords.allowed)
      case (_, .passed): .passed
      case (_, .next): .next(MacIntroductionWords.nextUp)
      case (.reopening, .present): .asked
      case (.allow, .present), (.reopen, .present): isAsked ? .asked : .present
      }
    return MacPermissionState(
      id: row.id,
      symbol: row.symbol,
      title: row.title,
      detail: waits(for: row.status, turn, isAsked: isAsked) ?? reason,
      standing: standing,
      ask: ask(for: permission, row.status, facts)
    )
  }

  // What Echo waits for, in place of what the permission is for; nil while it waits for nothing. macOS tells a running
  // app about Screen Recording only after it reopens, so once asked for, or on and refused, its row says so whatever
  // its turn.
  private static func waits(for status: PermissionRowState.Status, _ turn: Turn, isAsked: Bool) -> String? {
    switch status {
    case .reopening(let reopening): reopening
    case .reopen(_, allow: nil): SettingsWords.cantBeSeen
    case .reopen where isAsked: MainWords.turnOnThenReopen
    case .allow where isAsked && turn == .present: MacIntroductionWords.waiting
    case .on, .allow, .reopen: nil
    }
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
      pictureBlocked: window.pictureBlocked,
      reopening: window.reopening,
      macOS: facts.macOS
    )
  }
}
