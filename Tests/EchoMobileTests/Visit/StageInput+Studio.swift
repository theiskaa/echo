import EchoFront
import EchoUI

@testable import EchoMobile

extension StageInput {
  /// Studio's picture shows in `mode`, in a window that is key in an active scene.
  ///
  /// - Parameter mode: Watching or controlling.
  func show(_ mode: ViewerMode) {
    draw(.studio(mode))
    keyChanged(true)
    activeChanged(true)
  }
}
