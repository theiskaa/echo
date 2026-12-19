import EchoLink
import EchoWire

/// What an update that changes how Echo devices talk to each other says before it installs: that the Macs this device
/// opens need it too, naming those it last opened on the version this one speaks, as they can't be opened from here
/// until they update.
package enum UpdateWarning {
  /// The warning before installing a release.
  ///
  /// - Parameters:
  ///   - wire: The wire version the release speaks, if it says.
  ///   - paired: The paired Macs, or nil while they aren't known, being read or unreadable.
  ///   - looks: The names chosen for them.
  ///   - heard: The wire version each Mac spoke when last opened from here, by its ``PairedMac/choiceID``.
  ///   - current: The wire version this build speaks.
  /// - Returns: The sentence, or nil when the release speaks this build's version, or doesn't say, or this device
  ///   is known to open no Mac.
  package static func line(
    wire: Int?,
    paired: [PairedMac]?,
    looks: MacLooks,
    heard: [String: Int],
    current: Int = Int(WireVersion.current)
  ) -> String? {
    guard let wire, wire > current else {
      return nil
    }
    guard let paired else {
      return UpdateWarningWords.pairedMay
    }
    guard paired.contains(where: { $0.address != nil }) else {
      return nil
    }
    let names = behind(wire, paired: paired, looks: looks, heard: heard)
    return names.isEmpty ? UpdateWarningWords.everyMac : UpdateWarningWords.named(names)
  }

  /// The Macs this device opens that it last opened on an older version than `wire`, by the names shown here, in the
  /// order they are paired. A Mac only ever opened before Echo kept versions, or only ever connecting to this device,
  /// isn't named.
  ///
  /// - Parameters:
  ///   - wire: The wire version the release speaks.
  ///   - paired: The paired Macs.
  ///   - looks: The names chosen for them.
  ///   - heard: The wire version each Mac spoke when last opened from here, by its ``PairedMac/choiceID``.
  /// - Returns: Their names.
  package static func behind(_ wire: Int, paired: [PairedMac], looks: MacLooks, heard: [String: Int]) -> [String] {
    paired.compactMap { mac in
      guard mac.address != nil, let spoke = heard[mac.choiceID], spoke < wire else {
        return nil
      }
      return looks.look(mac.choiceID)
        .shownName(own: mac.name)
    }
  }
}
