import Foundation

/// What an update that changes how Echo devices talk to each other says before it installs, on every device that
/// opens Macs.
package enum UpdateWarningWords {
  /// When Echo knows of no Mac still on the version this one speaks.
  package static let everyMac = String(
    localized: "The devices you open from here need this update too.",
    comment: "Before an update that changes how Echo devices talk to each other: no Mac is known to be behind"
  )

  /// When Echo can't say yet which Macs this one opens.
  package static let pairedMay = String(
    localized: "Devices you open from here may need this update too.",
    comment: "Before an update that changes how Echo devices talk to each other: the paired Macs aren't read yet"
  )

  /// The most Macs named, past which only the first is and the rest are counted, so the card stays short.
  static let namedAtMost = 2

  /// The Macs last opened from here on an older version, named.
  ///
  /// - Parameter names: Their names as shown here, one at least.
  /// - Returns: The sentence.
  package static func named(_ names: [String]) -> String {
    let names = names.map(bounded)
    if names.count == 1, let name = names.first {
      return String(
        localized: "\(name) needs this update too, or you won’t be able to open it from here.",
        comment: "Before an update that changes how Echo devices talk to each other: the one Mac known to be behind"
      )
    }
    if names.count > namedAtMost, let first = names.first {
      let others = names.count - 1
      return String(
        localized: """
          \(first) and \(others) other devices need this update too, or you won’t be able to open them from \
          here.
          """,
        comment: "Before an update that changes how Echo devices talk to each other: one Mac behind, and how many more"
      )
    }
    let list = names.formatted(.list(type: .and))
    return String(
      localized: "\(list) need this update too, or you won’t be able to open them from here.",
      comment: "Before an update that changes how Echo devices talk to each other: the Macs known behind, as a list"
    )
  }

  // A Mac's own name, cut to the longest a name chosen in Echo may be, so two of them still fit the card.
  private static func bounded(_ name: String) -> String {
    name.count > MacName.longest ? String(name.prefix(MacName.longest)) + "…" : name
  }
}
