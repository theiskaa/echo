import EchoFront
import EchoLink

extension UpdateController {
  /// What a release warns of on this Mac before it installs (``UpdateWarning``): that the Macs it opens need it too,
  /// naming those last opened from here on an older version than the release speaks.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs now, or nil while they aren't known.
  ///   - preferences: The names chosen for them, and the version each spoke when last opened from here.
  /// - Returns: The warning for a release, if any.
  static func warning(
    paired: @escaping () -> [PairedMac]?,
    preferences: Preferences
  ) -> (UpdateRelease) -> String? {
    { release in
      UpdateWarning.line(
        wire: release.wire,
        paired: paired(),
        looks: preferences.looks,
        heard: preferences.shared.wireVersions
      )
    }
  }
}
