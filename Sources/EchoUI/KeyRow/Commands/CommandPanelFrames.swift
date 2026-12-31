import SwiftUI

/// Where each command of the panel of the Mac's commands stands in the row's room (``KeyRowLayout/rowSpace``), handed
/// up to the panel.
struct CommandPanelFrames: PreferenceKey {
  static var defaultValue: [MacCommand: CGRect] {
    [:]
  }

  static func reduce(value: inout [MacCommand: CGRect], nextValue: () -> [MacCommand: CGRect]) {
    value.merge(nextValue()) { $1 }
  }
}
