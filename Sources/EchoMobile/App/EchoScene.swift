import SwiftUI

/// Echo on an iPad: one window, its Macs in a sidebar beside the page of the one chosen, with Echo's items in the menu
/// bar.
public struct EchoScene: Scene {
  /// Creates the scene.
  public init() {}

  /// The scene's content.
  public var body: some Scene {
    WindowGroup {
      MobileRoot()
    }
    .commands {
      MobileCommands()
    }
  }
}
