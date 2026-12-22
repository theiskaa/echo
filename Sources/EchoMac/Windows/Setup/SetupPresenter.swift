import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Setup's state. Screen Recording shows only while this Mac is shared: a Mac used only to look from needs
/// Accessibility alone.
enum SetupPresenter {
  /// Setup.
  ///
  /// - Parameter facts: What it draws from.
  /// - Returns: What Setup draws.
  static func state(_ facts: SetupFacts) -> SetupState {
    let sharing = facts.sharing
    let rows = Permission.needed(sharing: sharing)
      .map {
        SettingsPresenter.row(
          $0,
          on: facts.permissions[$0] ?? false,
          asked: facts.preferences.asked.contains($0),
          reopening: facts.reopening,
          macOS: facts.macOS
        )
      }
    let left = rows.filter { !$0.isOn }
      .map(\.title)
    let online = facts.onTailnet.filter { $0.online == true }
      .map(\.name)
    let nearby = facts.onNetwork.map(\.name)
    return SetupState(
      title: SetupWords.title,
      subtitle: SetupWords.subtitle,
      thisMacTitle: SetupWords.thisMac,
      share: SwitchRowState(title: SettingLabelWords.shareThisMac, detail: SetupWords.shareDetail, isOn: sharing),
      shareProblem: SettingsPresenter.shareProblem(facts.problem),
      shareSymbol: "rectangle.on.rectangle",
      permissions: rows,
      thisMacFootnote: SetupWords.thisMacFootnote,
      findingTitle: SetupWords.finding,
      tailscale: tailscale(installed: facts.tailscaleInstalled, online: online),
      network: FinderRowState(
        symbol: "wifi",
        title: SetupWords.network,
        detail: nearby.isEmpty ? SetupWords.noneYet : SetupWords.found(nearby),
        on: nearby.isEmpty ? nil : SettingsWords.on,
        action: nil
      ),
      findingFootnote: SetupWords.findingFootnote,
      newMacsTitle: SetupWords.newMacs,
      approveTitle: SetupWords.approve,
      approveSymbol: "checkmark.shield",
      approveDetail: SetupWords.approveDetail,
      newMacs: NewMacsRowState(
        title: SetupWords.newMacsCan,
        detail: SetupWords.newMacsCanDetail,
        symbol: "hand.point.up.left",
        watchAndControl: SettingsWords.watchAndControl,
        onlyWatch: SettingsWords.onlyWatch,
        control: facts.preferences.newMacsControl
      ),
      unlockTitle: SetupWords.unlock,
      unlockSymbol: "lock.open",
      unlockDetail: SetupWords.unlockDetail,
      pairCode: SettingsPresenter.pairCodeRow(isEnabled: true),
      status: left.isEmpty ? SetupWords.ready : SetupWords.left(left),
      later: left.isEmpty ? nil : SetupWords.later,
      done: SetupWords.done
    )
  }

  // Without Tailscale the row offers to get it; with it and nothing online, to open it, where the person signs in.
  // Opening is offered only once it is installed, as opening a missing app shows nothing.
  private static func tailscale(installed: Bool, online: [String]) -> FinderRowState {
    let (detail, action): (String, RowAction?) =
      if !installed {
        (SetupWords.findsAnywhere, RowAction(title: SetupWords.getTailscale, event: .getTailscale))
      } else if online.isEmpty {
        (SetupWords.noneOnline, RowAction(title: SetupWords.openTailscale, event: .openTailscale))
      } else {
        (SetupWords.found(online), nil)
      }
    return FinderRowState(
      symbol: "point.3.connected.trianglepath.dotted",
      title: SetupWords.tailscale,
      detail: detail,
      on: action == nil ? SettingsWords.on : nil,
      action: action
    )
  }
}
