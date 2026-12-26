import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Foundation
import SwiftUI

/// The panel's state and the glyph's, from the app's.
enum PanelPresenter {
  /// How many Macs the menu bar panel lists at most: it is a glance, and the main window lists them all.
  static let most = 5

  /// The panel.
  ///
  /// - Parameter facts: What it draws from.
  /// - Returns: What the panel draws.
  static func state(_ facts: PanelFacts) -> PanelState {
    let (sharing, macs, looks, problem) = (facts.sharing, facts.macs, facts.looks, facts.problem)
    let rows = rows(facts)
    let left = macs.count - rows.count
    let need = need(facts)
    // With something missing it says only that sharing is on: what others can do then is the callout's to say.
    let shared = need == nil ? MenuWords.sharingOn : MainWords.thisMacShared
    return PanelState(
      shareTitle: SettingLabelWords.shareThisMac,
      shareDetail: facts.handingOver ? UpdateWords.reopening : sharing ? shared : MenuWords.sharingOff,
      isSharing: sharing,
      callout: problem.flatMap(callout),
      problemLine: problem.flatMap(line),
      person: person(facts.host, since: facts.since ?? facts.now, looks: looks),
      section: MacWords.yourMacs,
      macs: rows,
      isLooking: facts.looking && macs.isEmpty,
      lookingTitle: MacWords.lookingForMacs,
      emptyTitle: MenuWords.noMacsTitle,
      emptyDetail: facts.localNetworkOff ? MainWords.localNetworkOff : MenuWords.noMacsDetail,
      addMac: MacWords.pair,
      openEcho: MenuWords.openEcho,
      settings: MenuBarWords.settings,
      settingsKeys: MenuKeys.settings.shown,
      settingsKey: MenuKeys.settings.key,
      checkUpdates: MenuWords.checkUpdates,
      quit: MenuWords.quit,
      quitKeys: MenuKeys.quit.shown,
      quitKey: MenuKeys.quit.key,
      more: left > 0 ? MenuWords.more(left) : nil,
      // Only a shared Mac can be paired with, so only then is there a code to show.
      pairCode: sharing ? PairCodeWords.menu : nil,
      // An update hands sharing over as it stands: the switch holds until Echo quits or opens again.
      canShare: !facts.handingOver,
      need: need,
      statusColor: facts.statusColor
    )
  }

  /// The glyph.
  ///
  /// - Parameters:
  ///   - sharing: Whether this Mac is shared.
  ///   - wanted: Whether the person chose to share it, while Echo is open to sessions and sharing waits for nothing.
  ///   - host: What the service says.
  ///   - connection: What this Mac opens.
  ///   - visiting: Whether another Mac is open here.
  ///   - looks: The names the person chose, which name the Mac using this one by its key over its own.
  /// - Returns: What the glyph says.
  static func glyph(
    sharing: Bool,
    wanted: Bool = false,
    host: HostState,
    connection: Connection,
    visiting: Bool = false,
    looks: MacLooks = MacLooks()
  ) -> GlyphState {
    if let own = host.viewer {
      guard host.viewerHears else {
        return .inUse
      }
      let look = host.viewerKey.map(looks.look(ofKey:)) ?? MacLook()
      return .hearing(look.shownName(own: own))
    }
    if host.request != nil || connection.opening != nil {
      return .connecting
    }
    if visiting {
      return .visiting
    }
    if wanted, !sharing {
      return .notShared
    }
    return sharing ? .sharing : .idle
  }

  // Which Macs are listed first where not all are: the one open here; of the person's own, those that share, those
  // that may still open, then those that can't; and last the Macs only found nearby.
  private enum Turn: Comparable {
    case here, sharing, maybe, closed, nearby
  }

  // The Macs' rows, always in the order listed: past the most, their turns say which stay, so no row changes places
  // under the pointer as the Macs answer.
  private static func rows(_ facts: PanelFacts) -> [PanelMac] {
    let row = { (address: String?) in address.map { facts.visit?.row(opened: $0, in: facts.macs) ?? $0 } }
    let (opening, visiting) = (row(facts.connection.opening), row(facts.visiting))
    let turn = { turn($0, opening: opening == $0.id, visiting: visiting == $0.id) }
    let first = facts.macs.sorted { turn($0) < turn($1) }
      .prefix(facts.most)
    let kept = Set(first.map(\.id))
    let listed = facts.macs.filter { kept.contains($0.id) }
    return MacRowPresenter.rows(listed, looks: facts.looks, opening: opening, visiting: visiting)
      .map(\.row)
  }

  private static func turn(_ mac: ListedMac, opening: Bool, visiting: Bool) -> Turn {
    switch MacAvailability.of(mac, opening: opening, visiting: visiting) {
    case .opening, .visiting: .here
    case _ where mac.pairedKey == nil: .nearby
    // One not asked yet counts as sharing, so as few rows as may be come and go while the answers come in.
    case .sharing, .unknown: .sharing
    case .otherKey, .outOfReach: .maybe
    case .notSharing, .offline: .closed
    }
  }

  private static func person(_ host: HostState, since: Date, looks: MacLooks) -> PanelPerson? {
    guard let person = SharingPerson(host, since: since, looks: looks) else {
      return nil
    }
    let since = person.since
    let (doing, detail) =
      switch person.condition {
      case .unseen: (MenuWords.connected, SharingWords.connected(since: since))
      case .watchingOnly: (MenuWords.watching, SharingWords.watchingOnly(since: since))
      case .controlling: (MenuWords.controlling, MenuWords.controlling(since: since))
      case .watching: (MenuWords.watching, MenuWords.watching(since: since))
      }
    return PanelPerson(
      name: person.name,
      symbol: person.icon.symbol,
      detail: detail,
      doing: doing,
      stop: MenuWords.stop,
      hearing: host.viewerHears ? MenuWords.hearsSound : nil,
      stopSound: MenuWords.stopSound
    )
  }

  // A problem the panel can offer a way past is a callout; one whose fix is a restart or free space stays a line.
  private static func callout(_ problem: Problem) -> PanelCallout? {
    switch problem {
    case .link(.cantListen):
      PanelCallout(
        title: MenuWords.sharingCouldntStart,
        detail: MenuWords.anotherCopy,
        actions: [.init(title: MenuWords.tryAgain, event: .share(true))]
      )
    case .pairAgain:
      pairAgain(because: MenuWords.pairAgainDetail)
    case .listLost:
      pairAgain(because: MenuWords.listLostDetail)
    case .reopenFailed:
      PanelCallout(
        title: MenuWords.couldntReopen,
        detail: MenuWords.quitAndOpen,
        actions: [.init(title: MenuWords.quit, event: .quit)]
      )
    case .link, .choicesUnread:
      nil
    }
  }

  private static func pairAgain(because detail: String) -> PanelCallout {
    PanelCallout(
      title: MenuWords.pairAgainTitle,
      detail: detail,
      actions: [
        .init(title: MenuWords.showMacs, event: .openEcho),
        .init(title: MenuWords.done, event: .pairAgainSeen),
      ]
    )
  }

  private static func line(_ problem: Problem) -> String? {
    callout(problem) == nil ? problem.description : nil
  }
}
