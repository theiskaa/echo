import EchoFront
import EchoLink
import EchoUI
import Foundation

extension EchoController {
  /// This Mac's name, as other Macs see it: the one the person chose, else its own.
  var name: String {
    preferences.looks.thisDevice.shownName(own: ownName)
  }

  /// This Mac's own name, which the person's choice takes the place of.
  var ownName: String {
    thisMac?.name ?? ""
  }

  /// The names and icons the person chose.
  var looks: MacLooks {
    preferences.looks
  }

  /// Whether a look for the other Macs can find any: not without this Mac's key.
  var canLook: Bool {
    thisMac != nil
  }

  /// The paired Macs.
  var macs: [PairedMac] {
    directory.paired
  }

  /// What the menu bar panel draws.
  ///
  /// - Parameters:
  ///   - permissions: Whether each permission is on.
  ///   - macOS: This Mac's macOS, which names the permissions.
  /// - Returns: The panel.
  func panel(permissions: [Permission: Bool], macOS: OperatingSystemVersion) -> PanelState {
    panel(
      looks: preferences.looks,
      macs: directory.listed,
      most: PanelPresenter.most,
      permissions: permissions,
      macOS: macOS
    )
  }

  /// What the menu bar panel draws, with the names and icons given, as while the main window shows a name being typed.
  ///
  /// - Parameters:
  ///   - looks: The names and icons to show.
  ///   - macs: The Macs to list, from ``MacDirectory/listed`` as the draw already read them.
  ///   - most: How many of them to list at most; every one unless given, as the main window does.
  ///   - permissions: Whether each permission is on.
  ///   - macOS: This Mac's macOS, which names the permissions.
  /// - Returns: The panel.
  func panel(
    looks: MacLooks,
    macs: [ListedMac],
    most: Int = .max,
    permissions: [Permission: Bool],
    macOS: OperatingSystemVersion
  ) -> PanelState {
    let visit = viewer?.visit
    return PanelPresenter.state(
      PanelFacts(
        sharing: sharing,
        host: host,
        since: personSince,
        macs: macs,
        most: most,
        connection: visit?.connection ?? .idle,
        problem: problem,
        looking: isLooking,
        localNetworkOff: search.localNetworkOff,
        visiting: visit?.visiting,
        visit: visit?.shown,
        looks: looks,
        now: now(),
        handingOver: handingOver,
        permissions: permissions,
        asked: preferences.asked,
        reopening: isClosed,
        statusColor: preferences.statusColor,
        macOS: macOS
      )
    )
  }

  /// The status colour.
  var statusColor: StatusColor {
    preferences.statusColor
  }

  /// What the menu bar glyph shows.
  var glyph: GlyphState {
    PanelPresenter.glyph(
      sharing: sharing,
      wanted: preferences.shareThisMac && !isClosed && !sharingWaits,
      host: host,
      connection: viewer?.visit.connection ?? .idle,
      visiting: viewer?.visit.visiting != nil,
      looks: looks
    )
  }
}
