import SwiftUI

extension EnvironmentValues {
  /// What the trackpad's face is textured with; a debug launch may pick another to compare.
  @Entry public var padTexture = PadTexture.today
}
