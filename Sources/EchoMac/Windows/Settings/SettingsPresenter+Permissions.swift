import EchoFront
import EchoUI
import Foundation

/// Permissions' page, with where each stands, which the introduction, the banner and the main window's sidebar say too.
extension SettingsPresenter {
  /// Permissions: each with what it is for, or where it stands, under them that Reopen, which is here, couldn't, and
  /// how one is turned on, while one offers Allow….
  ///
  /// - Parameter facts: What Settings draws from.
  /// - Returns: The page.
  static func permissionsPage(_ facts: SettingsFacts) -> PermissionsPageState {
    let rows = Permission.allCases.map {
      row(
        $0,
        on: facts.permissions[$0] ?? false,
        asked: facts.preferences.asked.contains($0),
        pictureBlocked: facts.pictureBlocked,
        reopening: facts.reopening,
        macOS: facts.macOS
      )
    }
    return PermissionsPageState(
      title: SettingsWords.whatEchoNeeds,
      permissions: rows,
      problem: facts.problem == .reopenFailed ? shareProblem(.reopenFailed) : nil,
      stepsTitle: SettingsWords.stepsTitle,
      steps: rows.contains { offersAllow($0.status) } ? turnOnSteps : [],
      stepsNote: SettingsWords.stepsNote
    )
  }

  /// How a permission is turned on, in the steps that are true of either: Allow… opens the guide beside System
  /// Settings, Echo is dragged into the list there, and its switch is on. What only one needs, as Screen Recording's
  /// top list and Quit & Reopen, the guide says as the person gets there.
  static let turnOnSteps = [SettingsWords.stepAllow, GuideWords.dragHelp, GuideWords.stepSwitchAccessibility]

  // Whether a permission's control has Allow…, which the steps start from.
  private static func offersAllow(_ status: PermissionRowState.Status) -> Bool {
    switch status {
    case .allow: true
    case .reopen(_, let allow): allow != nil
    case .on, .reopening: false
    }
  }

  /// A permission's card, named as System Settings names it: On, or Allow…, with Reopen beside it for Screen
  /// Recording once asked. Asked and still off, it says so in one line, with the rarer fix as a hint; on, and refused
  /// until Echo reopens, it says that, with Reopen.
  static func row(
    _ permission: Permission,
    on: Bool,
    asked: Bool,
    pictureBlocked: Bool,
    reopening: Bool = false,
    macOS: OperatingSystemVersion
  ) -> PermissionRowState {
    // Each symbol even on both sides: one with a badge or an open side looks off its tile's centre though it isn't.
    let (symbol, tint, detail, offDetail) =
      switch permission {
      case .screenRecording:
        ("dot.viewfinder", RowTint.red, SettingsWords.screenRecordingDetail, SettingsWords.offReopen)
      case .accessibility:
        ("computermouse", RowTint.blue, SettingsWords.accessibilityDetail, SettingsWords.off)
      }
    let turnedDown = !on && asked
    let refused = on && permission.isRefused(pictureBlocked: pictureBlocked)
    return PermissionRowState(
      id: permission.rawValue,
      symbol: symbol,
      tint: tint,
      title: permission.title(on: macOS),
      detail: refused ? SettingsWords.cantBeSeen : turnedDown ? offDetail : detail,
      hint: turnedDown ? SettingsWords.alreadyOn : nil,
      isWarning: turnedDown || refused,
      status: status(permission, on: on, asked: asked, pictureBlocked: pictureBlocked, reopening: reopening)
    )
  }

  /// Where a permission stands, with the words of its control: On, or Allow…, with Reopen beside it for Screen
  /// Recording once asked, as macOS tells a running app about Screen Recording only after it reopens, so once asked it
  /// may already be on; on, and refused until Echo reopens, Reopen alone.
  static func status(
    _ permission: Permission,
    on: Bool,
    asked: Bool,
    pictureBlocked: Bool,
    reopening: Bool
  ) -> PermissionRowState.Status {
    if on, !permission.isRefused(pictureBlocked: pictureBlocked) {
      .on(SettingsWords.on, change: SettingsWords.changeInSystemSettings)
    } else if on || (asked && permission == .screenRecording) {
      reopening
        ? .reopening(SettingsWords.reopening)
        : .reopen(SettingsWords.reopen, allow: on ? nil : SettingsWords.allow)
    } else {
      .allow(SettingsWords.allow)
    }
  }
}
