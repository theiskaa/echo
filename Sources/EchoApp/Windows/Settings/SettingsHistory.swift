import EchoUI

/// The sections Settings has shown, in the order visited, and where it stands among them: back and forward move along
/// them, and turning to another section from anywhere drops those ahead, as a browser's history does.
struct SettingsHistory: Equatable {
  private var visits: [SettingsSection]
  private var place = 0

  /// Starts at a section.
  ///
  /// - Parameter section: The section shown first.
  init(_ section: SettingsSection) {
    visits = [section]
  }

  /// The section shown.
  var shown: SettingsSection {
    visits[place]
  }

  /// The section back goes to; nil at the first.
  var back: SettingsSection? {
    place > 0 ? visits[place - 1] : nil
  }

  /// The section forward goes to; nil at the last.
  var forward: SettingsSection? {
    place < visits.count - 1 ? visits[place + 1] : nil
  }

  /// Turns to a section: those ahead are dropped, and the section shown again changes nothing.
  ///
  /// - Parameter section: The section.
  mutating func visit(_ section: SettingsSection) {
    guard section != shown else {
      return
    }
    visits.removeSubrange((place + 1)...)
    visits.append(section)
    place += 1
  }

  /// Goes back a section, where there is one.
  mutating func goBack() {
    place = max(place - 1, 0)
  }

  /// Goes forward a section, where there is one.
  mutating func goForward() {
    place = min(place + 1, visits.count - 1)
  }
}
