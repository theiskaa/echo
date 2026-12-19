import SwiftUI

extension EnvironmentValues {
  /// The pinch moving the picture, which the pad under it follows at each refresh; nil where no stage pinches.
  @Entry public var livePinch: LivePinch?
}
