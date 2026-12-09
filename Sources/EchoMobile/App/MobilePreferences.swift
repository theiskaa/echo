import EchoFront
import EchoUI
import Foundation
import Observation

/// What this iPad keeps in its user defaults across launches: the name the Macs see it by, when each Mac was last
/// opened from it, the person's choice in the window, which Echo opens on again, and the visit the stage left as the
/// scene went to the background, which a scene made again soon after dials again.
@Observable
final class MobilePreferences {
  private enum Key {
    static let name = "name"
    static let lastOpened = "lastOpened"
    static let choice = "choice"
    static let left = "left"
  }

  @ObservationIgnored private let defaults: UserDefaults

  /// This iPad's name as the person typed it; nil, or nothing but spaces, keeps "iPad".
  var name: String? {
    didSet { defaults.set(name, forKey: Key.name) }
  }

  /// When each Mac was last opened from this iPad, by its paired key or else its address, which its page says.
  var lastOpened: [String: Date] {
    didSet { defaults.set(lastOpened.mapValues(\.timeIntervalSinceReferenceDate), forKey: Key.lastOpened) }
  }

  /// The row chosen in the window and which column is in front, kept as they change: iOS may end Echo in the
  /// background, and it opens on them again.
  var choice: MobileChoice {
    didSet { defaults.set(choice.rawValue, forKey: Key.choice) }
  }

  /// The visit the stage left as the scene went away, kept by the stage alone (``StageController``): until the visit
  /// carries on or ends, or a scene made again after iOS ended Echo takes it.
  var left: StageLeft? {
    didSet { defaults.set(left?.rawValue, forKey: Key.left) }
  }

  /// Reads the choices.
  ///
  /// - Parameter defaults: Where they are kept.
  init(_ defaults: UserDefaults = .standard) {
    self.defaults = defaults
    name = defaults.string(forKey: Key.name)
    let opened = defaults.dictionary(forKey: Key.lastOpened) as? [String: Double] ?? [:]
    lastOpened = opened.mapValues(Date.init(timeIntervalSinceReferenceDate:))
    let kept = defaults.string(forKey: Key.choice)
    choice = kept.flatMap(MobileChoice.init(rawValue:)) ?? MobileChoice()
    left = defaults.string(forKey: Key.left)
      .flatMap(StageLeft.init(rawValue:))
  }

  /// This iPad's name and icon, and the Macs' as shown here: the iPad's as chosen, and each Mac's own.
  var looks: MacLooks {
    var looks = MacLooks()
    looks.thisMac = MacLook(name: name.flatMap { MacName.chosen($0, own: MobileWords.iPad) }, icon: .iPad)
    return looks
  }

  /// The name the Macs see this iPad by.
  var shownName: String {
    looks.thisMac.shownName(own: MobileWords.iPad)
  }
}
