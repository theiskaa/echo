import SwiftUI

extension Typography {
  /// A Mac's name on its page.
  static let pageTitle = Platform.pick(mac: Font.system(size: 26, weight: .semibold), mobile: Font.title.bold())
  /// The title a page opens with while it has no Mac to show, such as "Add a Device".
  static let introTitle = Platform.pick(mac: Font.system(size: 20, weight: .semibold), mobile: Font.title.bold())
  /// The title a page of groups opens with at its leading edge, as a list's large title on iOS.
  static let listTitle = Font.largeTitle.bold()
  /// The button that opens a Mac.
  static let pageButton = Platform.pick(mac: Font.system(size: 15, weight: .semibold), mobile: Font.headline)
  /// The switch prompt's question.
  static let promptTitle = Font.system(size: 15, weight: .semibold)
}
