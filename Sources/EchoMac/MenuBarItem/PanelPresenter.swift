import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Foundation
import SwiftUI

/// The panel's state and the glyph's, from the app's.
enum PanelPresenter {
  /// The panel.
  ///
  /// - Parameter facts: What it draws from.
  /// - Returns: What the panel draws.
  static func state(_ facts: PanelFacts) -> PanelState {
    let (sharing, macs, looks, problem) = (facts.sharing, facts.macs, facts.looks, facts.problem)
    return PanelState(
      shareTitle: SettingLabelWords.shareThisMac,
      shareDetail: facts.handingOver ? UpdateWords.reopening : sharing ? MenuWords.sharingOn : MenuWords.sharingOff,
      isSharing: sharing,
      callout: problem.flatMap(callout),
      problemLine: problem.flatMap(line),
      person: person(facts.host, since: facts.since ?? facts.now, looks: looks),
      section: MacWords.yourMacs,
      macs: macs.map {
        MacRowPresenter.row(
          $0,
          look: looks.look(of: $0),
          opening: facts.connection.opening,
          visiting: facts.visiting
        )
      },
      isLooking: facts.looking && macs.isEmpty,
      lookingTitle: MacWords.lookingForMacs,
      emptyTitle: MenuWords.noMacsTitle,
      emptyDetail: MenuWords.noMacsDetail,
      openSetup: MenuWords.openSetup,
      settings: MenuBarWords.settings,
      settingsKeys: MenuKeys.settings.shown,
      settingsKey: MenuKeys.settings.key,
      checkUpdates: MenuWords.checkUpdates,
      quit: MenuWords.quit,
      quitKeys: MenuKeys.quit.shown,
      quitKey: MenuKeys.quit.key,
      // Only a shared Mac can be paired with, so only then is there a code to show.
      pairCode: sharing ? PairCodeWords.menu : nil,
      // An update hands sharing over as it stands: the switch holds until Echo quits or opens again.
      canShare: !facts.handingOver
    )
  }

  /// The glyph.
  ///
  /// - Parameters:
  ///   - sharing: Whether this Mac is shared.
  ///   - wanted: Whether the person chose to share it, while Echo is open to sessions.
  ///   - host: What the service says.
  ///   - connection: What this Mac opens.
  ///   - looks: The names the person chose, which name the Mac using this one by its key over its own.
  /// - Returns: What the glyph says.
  static func glyph(
    sharing: Bool,
    wanted: Bool = false,
    host: HostState,
    connection: Connection,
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
    if wanted, !sharing {
      return .notShared
    }
    return sharing ? .sharing : .idle
  }

  private static func person(_ host: HostState, since: Date, looks: MacLooks) -> PanelPerson? {
    guard let person = SharingPerson(host, since: since, looks: looks) else {
      return nil
    }
    let (since, words) = (person.since, SharingWords.self)
    // What this Mac can't give, as the banner says it.
    let (doing, detail, fix): (String, String, String?) =
      switch person.condition {
      case .unseen: (MenuWords.connected, words.connected(since: since), words.needsScreenRecording)
      case .watchingOnly: (MenuWords.watching, words.watchingOnly(since: since), words.needsAccessibility)
      case .controlling: (MenuWords.controlling, MenuWords.controlling(since: since), nil)
      case .watching: (MenuWords.watching, MenuWords.watching(since: since), nil)
      }
    return PanelPerson(
      name: person.name,
      symbol: person.icon.symbol,
      detail: detail,
      doing: doing,
      stop: MenuWords.stop,
      fix: fix,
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
        .init(title: MenuWords.showMacs, event: .showMacs),
        .init(title: MenuWords.done, event: .pairAgainSeen),
      ]
    )
  }

  private static func line(_ problem: Problem) -> String? {
    callout(problem) == nil ? problem.description : nil
  }
}
