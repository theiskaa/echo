import EchoUI

extension PanelPresenter {
  /// The first permission this Mac needs while it is shared, one that is off or that macOS refuses until Echo reopens,
  /// with what its row in Settings offers.
  ///
  /// - Parameter facts: What the panel draws from.
  /// - Returns: The callout, or nil while nothing is needed.
  static func need(_ facts: PanelFacts) -> PanelCallout? {
    guard facts.sharing else {
      return nil
    }
    return Permission.allCases.lazy
      .compactMap { need($0, facts) }
      .first
  }

  private static func need(_ permission: Permission, _ facts: PanelFacts) -> PanelCallout? {
    let isOn = facts.permissions[permission] != false
    let (off, missed) =
      switch permission {
      case .screenRecording: (MainWords.screenRecordingOff, MainWords.screenRecordingOffDetail)
      case .accessibility:
        (MainWords.accessibilityOff(permission.title(on: facts.macOS)), MainWords.accessibilityOffDetail)
      }
    let status = SettingsPresenter.status(
      permission,
      on: isOn,
      asked: facts.asked.contains(permission),
      pictureBlocked: facts.host.pictureBlocked,
      reopening: facts.reopening
    )
    let allow = { PanelCallout.Action(title: $0, event: .allow(permission.rawValue)) }
    let reopen = { PanelCallout.Action(title: $0, event: .reopen) }
    return switch status {
    case .allow(let title):
      PanelCallout(title: off, detail: missed, actions: [allow(title)])
    case .reopen(let title, let again?):
      PanelCallout(title: off, detail: MainWords.turnOnThenReopen, actions: [allow(again), reopen(title)])
    case .reopen(let title, nil):
      PanelCallout(title: MainWords.cantBeSeen, detail: MainWords.reopenToFix, actions: [reopen(title)])
    case .reopening(let reopening):
      PanelCallout(title: isOn ? MainWords.cantBeSeen : off, detail: reopening, actions: [])
    case .on:
      nil
    }
  }
}
