import EchoFront
import EchoUI
import Foundation

/// Sharing's page with its permission rows, the share problem, which the introduction says too, and where a
/// permission stands, which the introduction, the banner and the main window's sidebar say too.
extension SettingsPresenter {
  /// Sharing: This Mac's name and icon with Edit…, the switches with any problem under its own, and the permissions.
  ///
  /// - Parameters:
  ///   - facts: What Settings draws from.
  ///   - editing: This Mac's name and icon while they are changed here.
  /// - Returns: The page.
  static func sharingPage(_ facts: SettingsFacts, editing: MacEdit?) -> SharingPageState {
    let thisMac = facts.looks.thisDevice
    return SharingPageState(
      name: thisMac.shownName(own: facts.name),
      symbol: thisMac.shownIcon(own: facts.name)
        .symbol,
      nameDetail: SettingsWords.nameDetail,
      edit: MacEditorWords.edit,
      editor: editing.map { MacEditorPresenter.state($0, target: .thisMac, here: .mac) },
      sharingTitle: SettingsWords.sharing,
      share: SwitchRowState(
        title: SettingLabelWords.shareThisMac,
        detail: facts.handingOver ? UpdateWords.reopening : SettingsWords.shareDetail,
        isOn: facts.sharing,
        symbol: "rectangle.on.rectangle",
        tint: .green,
        isEnabled: !facts.handingOver
      ),
      shareProblem: shareProblem(facts.problem, reopening: facts.reopening),
      newMacs: NewMacsRowState(
        title: SettingsWords.newMacs,
        detail: SettingsWords.newMacsDetail,
        symbol: "checkmark.shield",
        watchAndControl: SettingsWords.watchAndControl,
        onlyWatch: SettingsWords.onlyWatch,
        control: facts.preferences.newMacsControl,
        tint: .blue
      ),
      openAtLogin: SwitchRowState(
        title: SettingsWords.openAtLogin,
        detail: SettingsWords.openAtLoginDetail,
        isOn: facts.openAtLogin,
        symbol: "power"
      ),
      openAtLoginProblem: loginProblem(failed: facts.openAtLoginFailed, waits: facts.openAtLoginWaits),
      permissionsTitle: SettingsWords.permissions,
      permissions: Permission.allCases.map {
        row(
          $0,
          on: facts.permissions[$0] ?? false,
          asked: facts.preferences.asked.contains($0),
          pictureBlocked: facts.pictureBlocked,
          reopening: facts.reopening,
          macOS: facts.macOS
        )
      },
      pairCode: pairCodeRow(isEnabled: !facts.handingOver && facts.canLook)
    )
  }

  /// A permission's row, named as System Settings names it: On, or Allow…, with Reopen beside it for Screen
  /// Recording once asked. Asked and still off, it says so in one line, with the rarer fix as a hint; on, and refused
  /// until Echo reopens, it says that, with Reopen.
  static func row(
    _ permission: Permission,
    on: Bool,
    asked: Bool,
    pictureBlocked: Bool = false,
    reopening: Bool = false,
    macOS: OperatingSystemVersion
  ) -> PermissionRowState {
    let (symbol, detail, offDetail, tint): (String, String, String, RowTint) =
      switch permission {
      case .screenRecording:
        ("rectangle.dashed.badge.record", SettingsWords.screenRecordingDetail, SettingsWords.offReopen, .red)
      case .accessibility:
        ("cursorarrow.click", SettingsWords.accessibilityDetail, SettingsWords.off, .blue)
      }
    let turnedDown = !on && asked
    let refused = on && permission.isRefused(pictureBlocked: pictureBlocked)
    return PermissionRowState(
      id: permission.rawValue,
      symbol: symbol,
      title: permission.title(on: macOS),
      detail: refused ? SettingsWords.cantBeSeen : turnedDown ? offDetail : detail,
      hint: turnedDown ? SettingsWords.alreadyOn : nil,
      isWarning: turnedDown || refused,
      status: status(permission, on: on, asked: asked, pictureBlocked: pictureBlocked, reopening: reopening),
      tint: tint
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
      .on(SettingsWords.on)
    } else if on || (asked && permission == .screenRecording) {
      reopening
        ? .reopening(SettingsWords.reopening)
        : .reopen(SettingsWords.reopen, allow: on ? nil : SettingsWords.allow)
    } else {
      .allow(SettingsWords.allow)
    }
  }

  /// What keeps Open at login from working, as its own row under the switch: a change macOS refused, mostly for a copy
  /// run from outside Applications, or one that waits for approval in Login Items.
  static func loginProblem(failed: Bool, waits: Bool) -> WarningRowState? {
    if failed {
      WarningRowState(
        text: SettingsWords.needsApplications,
        action: RowAction(title: SettingsWords.showInFinder, event: .showInFinder)
      )
    } else if waits {
      WarningRowState(
        text: SettingsWords.loginWaits,
        action: RowAction(title: SettingsWords.openLoginItems, event: .openLoginItems)
      )
    } else {
      nil
    }
  }

  /// What went wrong, as its own row under the share switch, and on the sheet that pairs an iPhone or iPad: Try Again
  /// where sharing couldn't start, Reopen where only that lets it, until Echo reopens, else the problem's sentence
  /// alone.
  static func shareProblem(_ problem: Problem?, reopening: Bool = false) -> WarningRowState? {
    guard let problem else {
      return nil
    }
    return switch problem {
    case .link(.cantListen):
      WarningRowState(
        text: SettingsWords.sharingCouldntStart,
        action: RowAction(title: SettingsWords.tryAgain, event: .share(true))
      )
    case .link(.overfull) where reopening:
      WarningRowState(text: SettingsWords.reopening, action: nil)
    case .link(.overfull):
      WarningRowState(text: problem.description, action: RowAction(title: SettingsWords.reopen, event: .reopen))
    default:
      WarningRowState(text: problem.description, action: nil)
    }
  }
}
