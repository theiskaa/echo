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
    let needed = Permission.needed(sharing: facts.sharing)
    let on = needed.filter {
      facts.permissions[$0] == true && !$0.isRefused(pictureBlocked: facts.pictureBlocked)
    }
    let steps = steps(needed.filter { !on.contains($0) }, facts)
    let shareProblem = SettingsPresenter.shareProblem(facts.problem, reopening: facts.reopening)
    // A problem is one more thing left, never "Ready" over its row, but for those nothing here can end: Macs that must
    // pair again, and settings that couldn't be read at launch.
    let problems =
      switch facts.problem {
      case .link, .reopenFailed: 1
      case .pairAgain, .listLost, .choicesUnread, nil: 0
      }
    let left = steps.count + problems
    return SetupState(
      title: SetupWords.title,
      line: SetupWords.left(left),
      steps: steps,
      thisMacTitle: SetupWords.thisMac,
      share: SwitchRowState(
        title: SettingLabelWords.shareThisMac,
        detail: facts.handingOver ? UpdateWords.reopening : SetupWords.shareDetail,
        isOn: facts.sharing,
        symbol: facts.looks.thisDevice.shownIcon(own: facts.name).symbol,
        isEnabled: !facts.handingOver
      ),
      shareProblem: shareProblem,
      allowed: on.map { allowed($0, facts) },
      devicesTitle: SetupWords.devices,
      devices: facts.canLook ? [macs(facts), tailscale(facts), phone(facts)].compactMap(\.self) : [],
      more: SetupWords.more,
      later: left == 0 ? nil : SetupWords.later,
      done: SetupWords.done
    )
  }

  // What is left, in the order the guide takes it, with the first one's Allow… the one to click. Screen Recording once
  // asked for has Reopen beside it, as only an Echo opened again sees it on; which one it needs, Echo can't tell.
  private static func steps(_ left: [Permission], _ facts: SetupFacts) -> [SetupStepState] {
    let ordered = Permission.guideOrder.filter(left.contains)
    return ordered.map { permission in
      let asked = facts.asked.contains(permission)
      var step = step(permission, asked: asked, facts)
      let allow = { RowAction(title: $0, event: .allow(permission.rawValue)) }
      let status = SettingsPresenter.status(
        permission,
        on: facts.permissions[permission] == true,
        asked: asked,
        pictureBlocked: facts.pictureBlocked,
        reopening: facts.reopening
      )
      switch status {
      case .on:
        break
      case .allow(let title):
        step.others = [allow(title)]
      case .reopen(let title, let again):
        step.others = [RowAction(title: title, event: .reopen), again.map(allow)].compactMap(\.self)
      case .reopening(let reopening):
        step.progress = reopening
      }
      if permission == ordered.first {
        step.main = step.others.popLast()
      }
      return step
    }
  }

  // Asked for and still off, a step says what to do in System Settings; the rarer fix is in the guide Allow… opens. One
  // left though it is on is refused until Echo reopens.
  private static func step(_ permission: Permission, asked: Bool, _ facts: SetupFacts) -> SetupStepState {
    let refused = facts.permissions[permission] == true
    let off = permission == .screenRecording ? SettingsWords.offReopen : SettingsWords.off
    let detail = asked ? off : permission.reason(sharing: facts.sharing)
    return SetupStepState(
      id: permission.rawValue,
      symbol: symbol(permission),
      title: refused ? MainWords.cantBeSeen : SetupWords.allow(name(permission, on: facts.macOS)),
      detail: refused ? MainWords.reopenToFix : detail
    )
  }

  private static func allowed(_ permission: Permission, _ facts: SetupFacts) -> SetupRowState {
    let control = facts.sharing ? SetupWords.theyControl : SetupWords.shortcutsGo
    return SetupRowState(
      id: permission.rawValue,
      symbol: symbol(permission),
      title: name(permission, on: facts.macOS),
      detail: permission == .screenRecording ? SetupWords.theySee : control,
      end: .done(SettingsWords.on)
    )
  }

  // As System Settings names it, but for the sound its name for Screen Recording also has.
  private static func name(_ permission: Permission, on macOS: OperatingSystemVersion) -> String {
    permission == .screenRecording ? SetupWords.screenRecording : permission.title(on: macOS)
  }

  private static func symbol(_ permission: Permission) -> String {
    switch permission {
    case .screenRecording: "display"
    case .accessibility: "cursorarrow"
    }
  }

  // The Macs the main window lists, those paired and those sharing nearby, or what makes one appear.
  private static func macs(_ facts: SetupFacts) -> SetupRowState {
    let names = facts.directory.listed.map { mac in
      let look = facts.looks.look(of: mac)
      return look.shownName(own: mac.name)
    }
    return SetupRowState(
      id: "macs",
      symbol: "desktopcomputer",
      title: names.isEmpty ? SetupWords.noMacs : SetupWords.found(names.count),
      detail: names.isEmpty ? SetupWords.noMacsDetail : SetupWords.list(names),
      end: names.isEmpty ? .nothing : .done(nil)
    )
  }

  // Only while it has a step for the person: to get it, or, once a look found no Mac there, to open it, where they sign
  // in. Opening is offered only once it is installed, as opening a missing app shows nothing.
  private static func tailscale(_ facts: SetupFacts) -> SetupRowState? {
    guard !facts.tailscaleInstalled || (facts.hasLooked && facts.directory.onTailnet.isEmpty) else {
      return nil
    }
    let (detail, action) =
      facts.tailscaleInstalled
      ? (SetupWords.sameAccount, RowAction(title: SetupWords.openTailscale, event: .openTailscale))
      : (SetupWords.findsAnywhere, RowAction(title: SetupWords.getTailscale, event: .getTailscale))
    return SetupRowState(
      id: "tailscale",
      symbol: "point.3.connected.trianglepath.dotted",
      title: SetupWords.tailscale,
      detail: detail,
      end: .action(action)
    )
  }

  // No code can be shown while an update hands sharing over.
  private static func phone(_ facts: SetupFacts) -> SetupRowState {
    let show = RowAction(title: PairCodeWords.showCode, event: .showPairCode)
    return SetupRowState(
      id: "phone",
      symbol: "iphone",
      title: SetupWords.phone,
      detail: PairCodeWords.rowDetail,
      end: facts.handingOver ? .nothing : .action(show)
    )
  }
}
