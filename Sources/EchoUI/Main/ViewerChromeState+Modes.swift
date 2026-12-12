import SwiftUI

extension ViewerChromeState {
  /// Watch and Control, as the capsule, the folded menu and the one button show them.
  var modes: [SegmentedCapsule<ViewerMode>.Item] {
    [item(.watching), item(.controlling)]
  }

  /// Watch or Control, as each of them shows it: the eye, or the pointer in the accent.
  ///
  /// - Parameter mode: The mode.
  /// - Returns: Its title, symbol and help.
  func item(_ mode: ViewerMode) -> SegmentedCapsule<ViewerMode>.Item {
    switch mode {
    case .watching: .init(value: mode, title: watch, symbol: "eye", help: watchHelp)
    case .controlling: .init(value: mode, title: control, symbol: "cursorarrow", accent: true, help: controlHelp)
    }
  }
}
