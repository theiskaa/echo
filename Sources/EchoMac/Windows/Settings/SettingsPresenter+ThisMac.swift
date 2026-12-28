import EchoFront
import EchoUI
import Foundation

/// This Mac's page, with the share switch and its problem, which the introduction and the pairing sheet say too.
extension SettingsPresenter {
  /// This Mac: its name and icon, where it stands, the switch that shares it with any problem under it, the code that
  /// pairs an iPhone or iPad, and what a new device may do.
  ///
  /// - Parameters:
  ///   - facts: What Settings draws from.
  ///   - editing: This Mac's name and icon while they are changed here.
  /// - Returns: The page.
  static func thisMacPage(_ facts: SettingsFacts, editing: MacEdit?) -> ThisMacPageState {
    ThisMacPageState(
      name: thisMacName(facts),
      symbol: facts.looks.thisDevice.shownIcon(own: facts.name, device: .mac)
        .symbol,
      standing: standing(facts),
      standingLine: standingLine(facts),
      detail: SettingsWords.lookDetail,
      edit: MacEditorWords.edit,
      editLabel: MacEditorWords.editLook,
      editor: editing.map { MacEditorPresenter.state($0, target: .thisMac, here: .mac) },
      share: share(facts, detail: SettingsWords.shareDetail),
      shareProblem: shareProblem(facts.problem, reopening: facts.reopening),
      newDevicesTitle: SettingsWords.newDevices,
      pairCode: pairCodeRow(isEnabled: canPair(facts)),
      newMacs: NewMacsRowState(
        title: SettingsWords.newMacs,
        detail: SettingsWords.newMacsDetail,
        watch: SettingsWords.watch,
        watchAndControl: SettingsWords.watchAndControl,
        control: facts.preferences.newMacsControl
      )
    )
  }

  /// Where this Mac stands, which the dot under its name says: that something is wrong before whether it is shared.
  static func standing(_ facts: SettingsFacts) -> ThisMacPageState.Standing {
    if facts.problem != nil {
      .problem
    } else if facts.sharing {
      .shared
    } else {
      .notShared
    }
  }

  /// That in words, under this Mac's name: whether it is shared, then that there is a problem, or how many of the
  /// paired devices can open it, which is none while it isn't shared; while an install hands sharing over, that Echo
  /// is updating.
  static func standingLine(_ facts: SettingsFacts) -> String {
    guard !facts.handingOver else {
      return SettingsWords.updating
    }
    let shared = facts.sharing ? SettingsWords.isShared : SettingsWords.notShared
    if facts.problem != nil {
      return SettingsWords.standing(shared, SettingsWords.hasProblem)
    }
    let more =
      facts.sharing ? SettingsWords.canOpen(facts.macs.count(where: \.mayConnectHere)) : SettingsWords.noneCanOpen
    return SettingsWords.standing(shared, more)
  }

  /// This Mac's name as Settings shows it: the one chosen for it or its own, or "This Mac" while Echo can't read its
  /// key, which its own comes with.
  ///
  /// - Parameter facts: What Settings draws from.
  /// - Returns: The name.
  static func thisMacName(_ facts: SettingsFacts) -> String {
    let name = facts.looks.thisDevice.shownName(own: facts.name)
    return name.isEmpty ? SettingsSection.thisMac.title : name
  }

  /// The switch that shares this Mac, which can't be changed while an install hands sharing over, and says so.
  ///
  /// - Parameters:
  ///   - facts: What Settings draws from.
  ///   - detail: The line under it otherwise.
  /// - Returns: The switch.
  static func share(_ facts: SettingsFacts, detail: String) -> SwitchRowState {
    SwitchRowState(
      title: SettingLabelWords.shareThisMac,
      detail: facts.handingOver ? UpdateWords.reopening : detail,
      isOn: facts.sharing,
      isEnabled: !facts.handingOver
    )
  }

  /// Whether a code to pair with can be asked for: not while an install hands sharing over, nor without this Mac's key.
  ///
  /// - Parameter facts: What Settings draws from.
  /// - Returns: Whether it can.
  static func canPair(_ facts: SettingsFacts) -> Bool {
    !facts.handingOver && facts.canLook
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
