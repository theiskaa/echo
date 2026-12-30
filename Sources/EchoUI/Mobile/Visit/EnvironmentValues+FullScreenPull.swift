import SwiftUI

extension EnvironmentValues {
  /// The finger sliding a side of full screen in or out, which that side follows; nil where no stage has one.
  @Entry public var fullScreenPull: FullScreenPull?
}
