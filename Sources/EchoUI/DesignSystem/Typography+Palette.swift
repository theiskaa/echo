import SwiftUI

extension Typography {
  /// What is typed in the command palette's card, larger than its rows, as Spotlight's field.
  static let paletteField = Platform.pick(mac: Font.system(size: 20), mobile: Font.title3)
}
