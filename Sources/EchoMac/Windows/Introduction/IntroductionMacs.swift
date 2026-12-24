import EchoFront
import EchoLink
import EchoUI

/// The Macs the introduction's last page lists, each once and by what each is to this one, which the page draws and its
/// looks go by. Pure.
struct IntroductionMacs {
  /// Those to pair with: found sharing and never paired from here. One a visit found nobody at isn't, though it stays
  /// listed until a look asks it again: the page looks for it.
  let found: [ListedMac]
  /// Whether one listed was left out, as a visit found nobody at it: the page looks for it again, whatever else it has.
  let hasSilent: Bool
  /// The keys of all that may open this Mac but were never opened from it, said only while the person shares it.
  let letIn: Set<KeyHash>
  /// The Macs among those that weren't found.
  let away: [PairedMac]
  /// Those paired from here.
  let paired: [PairedMac]

  /// Whether the list has no row.
  var isEmpty: Bool {
    found.isEmpty && away.isEmpty && paired.isEmpty
  }

  /// Sorts out the Macs known.
  ///
  /// - Parameters:
  ///   - directory: The Macs known and found.
  ///   - listed: Those the directory lists (``MacDirectory/listed``), read once for a whole draw.
  ///   - shares: Whether the person chose to share this Mac.
  init(_ directory: MacDirectory, listed: [ListedMac], shares: Bool) {
    let found = listed.filter { $0.pairedKey == nil && $0.sharing == true }
    let foundKeys = Set(found.compactMap { mac in mac.address.flatMap { directory.key(at: $0) } })
    let letIn = shares ? directory.paired.filter { $0.mayConnectHere && $0.address == nil } : []
    self.found = found
    hasSilent = listed.contains { $0.pairedKey == nil && $0.sharing == false }
    self.letIn = Set(letIn.map(\.key))
    away = letIn.filter { Self.isMac($0) && !foundKeys.contains($0.key) }
    paired = directory.paired.filter { $0.address != nil }
  }

  /// Whether a device known by its key is a Mac, by what it said it is, else by its name.
  ///
  /// - Parameter device: The device.
  /// - Returns: Whether it is.
  static func isMac(_ device: PairedMac) -> Bool {
    MacIcon.macs.contains(.shown(device.device, named: device.name))
  }
}
