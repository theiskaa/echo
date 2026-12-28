import SwiftUI

extension EnvironmentValues {
  /// The room the typing strip may take over what it stands on, which the keys row tells it, no more than what is under
  /// a fold across the room; endless elsewhere.
  @Entry var typingRoom = CGFloat.infinity
}
