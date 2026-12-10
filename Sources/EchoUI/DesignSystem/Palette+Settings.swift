import SwiftUI

extension Palette {
  /// A group of rows on the card, a step off the card's white in light; the window's group, in dark.
  static let groupOnCard = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  /// The tiles of Settings' sections where they are rows, as on iOS's first page, coloured as iOS's own Settings
  /// colours its rows: grey for the device's own settings and the app's, blue for the Macs, indigo for touch.
  static let sectionNeutral = Color.gray
  static let sectionMacs = Color.blue
  static let sectionTouch = Color.indigo
  static let sectionSharing = Color.green
  static let sectionPicture = Color.cyan
}
