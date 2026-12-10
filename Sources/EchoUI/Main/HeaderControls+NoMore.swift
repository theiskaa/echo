import SwiftUI

extension HeaderControls where More == EmptyView {
  /// Creates the controls, the folded menu holding them alone.
  ///
  /// - Parameters:
  ///   - state: What they draw.
  ///   - pulse: Bumped when the person clicks the picture while watching.
  ///   - folded: Whether they fold into one menu.
  ///   - send: Receives what the person does.
  init(state: ViewerChromeState, pulse: Int, folded: Bool = false, send: @escaping (MainEvent) -> Void) {
    self.init(state: state, pulse: pulse, folded: folded, send: send) {
      EmptyView()
    }
  }
}
